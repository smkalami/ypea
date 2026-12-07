classdef SA < ypea.Algorithm
    %SA Simulated Annealing with a population.
    %   Each of the pop_size solutions makes move_count random moves per sub
    %   iteration. With selection="pool" (default) all moves are ranked
    %   together, the solutions are ranked too, and the k-th best move becomes
    %   the candidate of the k-th best solution, so a promising solution can
    %   spread several candidates. With selection="chain" each solution keeps
    %   its own best move, giving independent chains, which can do better on
    %   hard rotated or hybrid functions and on combinatorial problems such as
    %   tours. A candidate is accepted if it is better, or else with
    %   probability exp(-delta / T). With pop_size=1 and move_count=1 this is
    %   classic SA.
    %
    %   delta follows the problem's comparison rules: with feasibility rules
    %   (the default) it is the difference in violation when the violations
    %   differ and the difference in objective otherwise, and with a penalty
    %   it is the difference in penalized objective. Set initial_temp to match
    %   the scale of these differences.
    %
    %   Settings
    %   max_sub_iter             Sub iterations per iteration, all at the same
    %                            temperature (default 10). Each sub iteration
    %                            makes move_count moves per solution.
    %   initial_temp, final_temp The temperature falls geometrically from
    %                            initial_temp to final_temp over the planned
    %                            length of the run, and never below final_temp
    %                            (defaults 1000 and 1).
    %   move_count               Moves per solution in each sub iteration
    %                            (default 5).
    %   selection                "pool" (default) or "chain", how candidates are
    %                            chosen from the moves.
    %   mutation_rate            Probability that a component changes in a move,
    %                            at least one changes (default 0.1).
    %   mutation_step_size       Standard deviation of the Gaussian move, in
    %                            code units (default 0.1).
    %   mutation_step_size_damp  The step size is multiplied by this after
    %                            every iteration (default 0.99).
    %   space                    "auto" (the default) chooses "native" when
    %                            every variable is a permutation, selection or
    %                            partition type, or when the operator settings
    %                            ask for it, and "encoded" otherwise.
    %                            "encoded" moves in the [0, 1] codes.
    %                            "native" applies the native mutation of each
    %                            variable type, and types without one use the
    %                            Gaussian move.
    %   operators                A struct with one field per variable name, each
    %                            holding an object with a mutate(x, rng) method,
    %                            a struct with a field mutate, or a cell
    %                            {[], mutate}, used in place of the default move
    %                            with space="native".
    %   mutation                 A ypea.operators.Mutation in place of the
    %                            Gaussian move, for example
    %                            ypea.operators.PolynomialMutation(). A code
    %                            operator needs space="encoded" or "auto", a
    %                            native one (NativeMutation) needs
    %                            space="native" or "auto" and
    %                            replaces the move of the variable types it
    %                            lists. Empty (default) keeps the default moves.
    %   pop_size                 Number of solutions (default 10), and the common
    %                            settings of ypea.Algorithm.
    %
    %   Reference: S. Kirkpatrick, C. D. Gelatt and M. P. Vecchi,
    %   "Optimization by simulated annealing", Science 220(4598), 1983, 671 to 680.

    properties (Constant)
        name = "Simulated Annealing"
        short_name = "SA"
    end

    properties
        max_sub_iter = 10
        initial_temp = 1000
        final_temp = 1
        move_count = 5
        selection = "pool"
        mutation_rate = 0.1
        mutation_step_size = 0.1
        mutation_step_size_damp = 0.99
        space = "auto"
        operators = []
        mutation = []
    end

    properties (Access = protected, Transient)
        temp = []
        temp_damp = []
        sigma = []
        native = []
    end

    methods
        function obj = SA(varargin)
            obj@ypea.Algorithm(varargin{:});
        end

        function validate(obj)
            validate@ypea.Algorithm(obj);
            check = @ypea.internal.check;
            check(ypea.internal.is_int(obj.max_sub_iter, 1), "max_sub_iter must be a positive integer");
            check(ypea.internal.is_int(obj.move_count, 1), "move_count must be a positive integer");
            check(isscalar(string(obj.selection)) && any(string(obj.selection) == ["chain", "pool"]), ...
                "selection must be ""chain"" or ""pool""");
            check(ypea.internal.is_real(obj.initial_temp, 0) && obj.initial_temp > 0, "initial_temp must be positive");
            check(ypea.internal.is_real(obj.final_temp, 0) && obj.final_temp > 0 && obj.final_temp <= obj.initial_temp, ...
                "final_temp must be positive and not above initial_temp");
            check(ypea.internal.is_real(obj.mutation_rate, 0, 1), "mutation_rate must be in [0, 1]");
            check(ypea.internal.is_real(obj.mutation_step_size, 0), "mutation_step_size must be nonnegative");
            check(ypea.internal.is_real(obj.mutation_step_size_damp, 0) && obj.mutation_step_size_damp > 0, ...
                "mutation_step_size_damp must be positive");
            check(isscalar(string(obj.space)) && any(string(obj.space) == ["auto", "encoded", "native"]), ...
                "space must be ""auto"", ""encoded"" or ""native""");
            check(isempty(obj.operators) || isstruct(obj.operators), ...
                "operators must be a struct with one field per variable name, or empty");
            ypea.operators.check_operator(obj.mutation, "mutation", string(obj.space));
        end
    end

    methods (Access = protected)
        function init_defaults(obj)
            obj.pop_size = 10;
        end

        function check_problem(obj, problem)
            ypea.operators.check_operator(obj.mutation, "mutation", ypea.operators.resolve_space(obj, problem), problem);
        end

        function initialize(obj)
            obj.pop = obj.initial_population();
            obj.temp = obj.initial_temp;
            % reach final_temp when the run ends, whichever limit binds first
            steps = obj.planned_iterations(obj.pop_size * obj.move_count * obj.max_sub_iter);
            obj.temp_damp = (obj.final_temp / obj.initial_temp) ^ (1 / steps);
            obj.sigma = obj.mutation_step_size;
            obj.native = [];
            obj.space_used = ypea.operators.resolve_space(obj, obj.problem);
            if obj.space_used == "native"
                obj.native = ypea.operators.NativeOperators(obj.problem, obj.operators, ...
                    "mutation", obj.mutation, "rate", obj.mutation_rate, "sigma", obj.mutation_step_size);
            end
        end

        function Y = move(obj, X)
            %MOVE Random moves of the solutions with codes X.
            if isempty(obj.native)
                if isempty(obj.mutation)
                    Y = obj.mutate(X);
                else
                    Y = obj.mutation.apply(X, obj.rng);
                end
                return
            end
            obj.native.set_sigma(obj.sigma);
            out = obj.native.apply("mutate", {X}, obj.rng, @(c) {obj.mutate(c)});
            Y = out{1};
        end

        function Y = mutate(obj, X)
            [n, d] = size(X);
            flag = obj.rng.random(n, d) <= obj.mutation_rate;
            flag(sub2ind([n, d], (1:n)', obj.rng.index(d, n, 1))) = true;
            Y = X + flag * obj.sigma .* obj.rng.standard_normal(n, d);
        end

        function iterate(obj)
            n = length(obj.pop);
            m = obj.move_count;
            cmp = obj.problem.comparator;
            for sub = 1:obj.max_sub_iter %#ok<FXUP>
                moves = obj.evaluate(obj.move(repelem(obj.pop.X, m, 1)));
                if string(obj.selection) == "pool"
                    % the n best moves of the whole pool against the current solutions, rank to rank
                    obj.pop = obj.sorted(obj.pop);
                    idx = obj.argsort(moves);
                    cand = moves.rows(idx(1:n));
                else
                    % best move of each solution (moves of solution i are rows (i-1)*m+1 .. i*m)
                    r = reshape(obj.ranks(moves), m, n)';
                    [~, j] = min(r, [], 2);
                    cand = moves.rows(((1:n)' - 1) * m + j);
                end
                accept = obj.better(cand, obj.pop);
                % delta from the comparator keys, so "worse" means the same as everywhere else:
                % the primary key difference, or the secondary one when the primary keys are equal.
                % Inf - Inf gives NaN, which counts as an infinitely worse move (never accepted).
                [pc, sc] = cmp.keys(cand.F, cand.V);
                [po, so] = cmp.keys(obj.pop.F, obj.pop.V);
                delta = pc - po;
                same = pc == po;
                delta(same) = sc(same) - so(same);
                delta(isnan(delta)) = Inf;
                p = exp(-delta / obj.temp);
                accept = accept | (obj.rng.random(n, 1) < p);
                obj.pop = obj.pop.replace(accept, cand);
            end
            obj.temp = max(obj.temp * obj.temp_damp, obj.final_temp);
            obj.sigma = obj.sigma * obj.mutation_step_size_damp;
        end
    end
end
