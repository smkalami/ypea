classdef MOEAD < ypea.Algorithm
    %MOEAD Multiobjective Evolutionary Algorithm Based on Decomposition (MOEA/D).
    %   MOEA/D turns the problem into N scalar subproblems, one per weight
    %   vector, and keeps one solution for each. The weight vectors are the
    %   Das and Dennis lattice on the unit simplex, and each subproblem has a
    %   neighborhood: the T subproblems with the closest weight vectors
    %   (itself included). Each iteration visits the subproblems in order.
    %   For subproblem i it picks two different neighbors at random, crosses
    %   their solutions to one child and mutates it, evaluates the child,
    %   updates the ideal point z (the best value of each objective found so
    %   far), and then the child replaces the solution of every neighbor j
    %   whose subproblem it solves at least as well.
    %
    %   Settings
    %   pop_size       The number of subproblems wanted (default 100). The
    %                  weights are the largest Das and Dennis lattice with at
    %                  most pop_size points, so the population may be smaller:
    %                  for 3 objectives, 100 gives 91 subproblems and 300 gives
    %                  300. For 2 objectives every size is exact.
    %   neighbors      T, the size of each neighborhood (default 20). It is
    %                  reduced to the number of subproblems when larger.
    %   decomposition  "tchebycheff" (the default, used in the paper's
    %                  continuous tests), "weighted_sum" (reaches only the
    %                  convex parts of a front) or "pbi" (penalty-based
    %                  boundary intersection).
    %   theta          The penalty factor of "pbi" (default 5).
    %   crossover      A ypea.operators.Crossover or empty. The default (empty)
    %                  is the paper's simulated binary crossover with index 20
    %                  and rate 1, ypea.operators.SBX(prob=1).
    %   mutation       A ypea.operators.Mutation or empty. The default (empty)
    %                  is the paper's polynomial mutation with index 20 and rate
    %                  1/n, ypea.operators.PolynomialMutation().
    %   space, operators  Native operators, as in ypea.NSGAII.
    %   update         "steady" (the default) follows the paper: each child is
    %                  evaluated on its own and updates the population before
    %                  the next child is bred, so a vectorized objective gives
    %                  no speed up. "generational" breeds all N children of an
    %                  iteration from the population at its start and
    %                  evaluates them in one call, then applies their updates
    %                  in subproblem order. This variant suits costly
    %                  objectives.
    %   max_archive    The largest size of Result.front. Empty (the default)
    %                  keeps every non-dominated solution.
    %
    %   The paper's external population EP is not kept, because every run
    %   already keeps the exact archive of non-dominated solutions
    %   (Result.front). The objectives are used as they are (no
    %   normalization), with each objective turned into minimization first.
    %
    %   Constraints. A child is compared with a neighbor's solution by the
    %   problem's own rule, applied to the subproblem values: with Deb's
    %   feasibility rules the smaller total violation wins and equal
    %   violations compare the subproblem values, and with
    %   constraints="penalty" the values g + penalty * violation are
    %   compared. The child replaces the solution when it is at least as good
    %   (the paper's "less than or equal"). The ideal point uses every
    %   evaluated solution, feasible or not.
    %
    %   References: Q. Zhang and H. Li (2007), MOEA/D: A multiobjective
    %   evolutionary algorithm based on decomposition, IEEE Transactions on
    %   Evolutionary Computation 11(6), 712 to 731. I. Das and J. E. Dennis
    %   (1998), Normal-boundary intersection, SIAM Journal on Optimization
    %   8(3), for the weight vectors.

    properties (Constant)
        name = "Multiobjective Evolutionary Algorithm Based on Decomposition"
        short_name = "MOEA/D"
    end

    properties
        neighbors = 20
        decomposition = "tchebycheff"
        theta = 5
        crossover = []
        mutation = []
        space = "auto"
        operators = []
        update = "steady"
        max_archive = []
    end

    properties (SetAccess = protected, Transient)
        weights = []       % one weight vector per subproblem (N x m)
        neighborhood = []  % the T closest subproblems of each subproblem (N x T), itself first
        ideal = []         % the best value of each objective so far, minimized (1 x m)
    end

    properties (Access = protected, Transient)
        cmp_ = []
        cross_ = []
        mutate_ = []
    end

    methods
        function obj = MOEAD(varargin)
            obj@ypea.Algorithm(varargin{:});
            obj.objectives = "multi";
        end

        function validate(obj)
            validate@ypea.Algorithm(obj);
            check = @ypea.internal.check;
            check(ypea.internal.is_int(obj.neighbors, 2), "neighbors must be an integer of at least 2");
            check(ypea.MOEAD.is_choice(obj.decomposition, ["tchebycheff", "weighted_sum", "pbi"]), ...
                "decomposition must be ""tchebycheff"", ""weighted_sum"" or ""pbi""");
            check(ypea.internal.is_real(obj.theta, 0), "theta must be nonnegative");
            check(ypea.MOEAD.is_choice(obj.update, ["steady", "generational"]), ...
                "update must be ""steady"" or ""generational""");
            ypea.operators.check_space(obj);
        end
    end

    methods (Static)
        function g = aggregate(F, weights, ideal, method, theta)
            %AGGREGATE Value of each subproblem (smaller is better), a column.
            %   g = ypea.MOEAD.aggregate(F, weights, ideal, method="tchebycheff", theta=5)
            %   F (n x m) holds objective values turned into minimization, weights
            %   (n x m or 1 x m) the weight vectors and ideal (1 x m) the reference
            %   point z. Zhang and Li (2007), Section II.
            %
            %   "tchebycheff": max_i w_i |f_i - z_i|
            %   "weighted_sum": sum_i w_i f_i
            %   "pbi": d1 + theta d2, where d1 = (f - z) . w / |w| is the distance
            %   along w and d2 the distance from f to the line through z with the
            %   unit direction w / |w|, as in Fig. 2 of Zhang and Li (2007) (the
            %   printed formula omits the normalization)
            %
            %   A zero weight times an infinite (worst) value counts as 0, and NaN
            %   as infinity.
            if nargin < 4
                method = "tchebycheff";
            end
            if nargin < 5
                theta = 5;
            end
            F = double(F);
            w = double(weights);
            diff_ = F - reshape(double(ideal), 1, []);
            unused = ~(w > 0) & true(size(F));  % zero weights, at the size of F
            switch method
                case "tchebycheff"
                    t = w .* abs(diff_);
                    t(unused) = 0;
                    g = max(t, [], 2);
                    g(any(isnan(t), 2)) = NaN;  % max skips NaN, Python's does not
                case "weighted_sum"
                    t = w .* F;
                    t(unused) = 0;
                    g = sum(t, 2);
                otherwise
                    u = w ./ sqrt(sum(w .^ 2, 2));
                    d1 = sum(diff_ .* u, 2);
                    d2 = sqrt(sum((diff_ - d1 .* u) .^ 2, 2));
                    g = d1 + theta * d2;
            end
            g(isnan(g)) = Inf;
        end
    end

    methods (Static, Access = private)
        function tf = is_choice(value, choices)
            tf = (ischar(value) || isstring(value)) && isscalar(string(value)) && any(string(value) == choices);
        end
    end

    methods (Access = protected)
        function check_problem(obj, problem)
            ypea.operators.check_space(obj, problem);
            m = problem.n_obj;
            ypea.internal.check(obj.pop_size >= m, ...
                sprintf("MOEA/D needs a pop_size of at least the number of objectives (%d)", m));
        end

        function initialize(obj)
            c = obj.problem.comparator;
            obj.cmp_ = ypea.Comparator("min", c.constraint_handling, c.penalty);
            obj.weights = ypea.benchmarks.das_dennis(obj.pop_size, obj.problem.n_obj);
            w = obj.weights;
            n = size(w, 1);
            t = min(obj.neighbors, n);
            dist = zeros(n);
            for k = 1:size(w, 2)
                dist = dist + (w(:, k) - w(:, k)') .^ 2;
            end
            [~, order] = sort(sqrt(dist), 2);  % stable, so each subproblem comes first
            obj.neighborhood = order(:, 1:t);
            sbx = ypea.operators.SBX(prob=1);
            pm = ypea.operators.PolynomialMutation();
            obj.space_used = ypea.operators.resolve_space(obj, obj.problem);
            if obj.space_used == "native"
                [obj.cross_, obj.mutate_] = ypea.operators.native_variation(obj.problem, obj.operators, ...
                    obj.crossover, obj.mutation, @(a, b, r) sbx.apply(a, b, r), @(a, r) pm.apply(a, r));
            else
                if ~isempty(obj.crossover)
                    sbx = obj.crossover;
                end
                if ~isempty(obj.mutation)
                    pm = obj.mutation;
                end
                obj.cross_ = @(a, b, r) sbx.apply(a, b, r);
                obj.mutate_ = @(a, r) pm.apply(a, r);
            end
            obj.pop = obj.initial_population(n);
            obj.ideal = min(obj.minimized(obj.pop.F), [], 1);
        end

        function iterate(obj)
            B = obj.neighborhood;
            [n, t] = size(B);
            cross = obj.cross_;
            mutate = obj.mutate_;
            % two different neighbors per subproblem, drawn for the whole iteration
            k = obj.rng.index(t, n, 1);
            k2 = mod(k + obj.rng.integers(0, t - 1, n, 1), t) + 1;
            if string(obj.update) == "generational"
                rows = (1:n)';
                a = B(sub2ind([n, t], rows, k));
                b = B(sub2ind([n, t], rows, k2));
                y = cross(obj.pop.X(a, :), obj.pop.X(b, :), obj.rng);
                start = obj.nfe;
                children = obj.evaluate(mutate(y, obj.rng));
                for i = 1:obj.nfe - start  % rows past max_nfe were not evaluated
                    obj.update_subproblems(i, children.rows(i));
                end
                return
            end
            for i = 1:n
                a = B(i, k(i));
                b = B(i, k2(i));
                y = cross(obj.pop.X(a, :), obj.pop.X(b, :), obj.rng);
                obj.update_subproblems(i, obj.evaluate(mutate(y, obj.rng)));
                if obj.evaluator.stop_reason ~= ""
                    break
                end
            end
        end

        function update_subproblems(obj, i, child)
            % the ideal point, then the neighbors of subproblem i that the child solves at least as well
            obj.ideal = min(obj.ideal, obj.minimized(child.F(1, :)));
            js = obj.neighborhood(i, :)';
            w = obj.weights(js, :);
            k = numel(js);
            g_new = obj.g(repmat(child.F(1, :), k, 1), w);
            g_old = obj.g(obj.pop.F(js, :), w);
            % replace where the child is no worse: not (old better than child)
            worse = obj.cmp_.better(g_old, obj.pop.V(js), g_new, repmat(child.V(1), k, 1));
            take = js(~worse);
            m = numel(take);
            obj.pop.X(take, :) = repmat(child.X(1, :), m, 1);
            obj.pop.F(take, :) = repmat(child.F(1, :), m, 1);
            obj.pop.V(take) = child.V(1);
        end

        function f = minimized(obj, F)
            f = obj.problem.comparator.sign .* F;
            f(isnan(f)) = Inf;
        end

        function v = g(obj, F, w)
            v = ypea.MOEAD.aggregate(obj.minimized(F), w, obj.ideal, obj.decomposition, obj.theta);
        end
    end
end
