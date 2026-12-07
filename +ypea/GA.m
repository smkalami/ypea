classdef GA < ypea.Algorithm
    %GA Genetic Algorithm with (mu + lambda) survival.
    %   Each iteration makes crossover_prob * pop_size children by crossover
    %   and mutation_prob * pop_size mutants. Parents, children and mutants
    %   are merged, and the best pop_size survive. Roulette wheel selection
    %   uses ranks, so it does not depend on the scale or sign of the
    %   objective.
    %
    %   Settings
    %   crossover_prob           Fraction of the population size produced by
    %                            crossover (default 0.7).
    %   crossover_inflation      gamma of blend crossover (default 0.5). Each
    %                            child component is a*x1 + (1 - a)*x2 with a
    %                            drawn from [-gamma, 1 + gamma] (BLX alpha), and
    %                            the second child is the mirror a*x2 + (1 - a)*x1
    %                            with the same a. The default is BLX-0.5.
    %   mutation_prob            Fraction of the population size produced by
    %                            mutation (default 0.3).
    %   mutation_rate            Fraction of components changed in a mutant
    %                            (default 0.1). 0 turns mutation off, also in
    %                            the native space.
    %   mutation_step_size       Standard deviation of the Gaussian mutation,
    %                            in code units (default 0.1).
    %   mutation_step_size_damp  The step size is multiplied by this after
    %                            every iteration (default 0.99).
    %   selection                "roulette" (rank-based roulette wheel, the
    %                            default), "tournament" or "random".
    %   selection_pressure       Roulette wheel probabilities are proportional
    %                            to exp(-selection_pressure * r), with the rank
    %                            r from 0 (best) to 1 (worst). Larger values
    %                            favor the best solutions more (default 5).
    %   tournament_size          Number of competitors in tournament selection
    %                            (default 3).
    %   space                    "auto" (the default) chooses "native" when
    %                            every variable is a permutation, selection or
    %                            partition type, or when the operator settings
    %                            ask for it, and "encoded" otherwise.
    %                            "encoded" works on the [0, 1] codes. "native"
    %                            decodes each variable, applies
    %                            its native operators (ypea.operators), and
    %                            encodes the children back. Types without
    %                            native operators use the code operators.
    %   operators                A struct with one field per variable name,
    %                            each holding an object with crossover and
    %                            mutate methods, a struct with fields crossover
    %                            and mutate, or a cell {crossover, mutate},
    %                            used in place of the defaults with
    %                            space="native". A missing or empty entry keeps
    %                            the default.
    %   crossover                A ypea.operators.Crossover in place of blend
    %                            crossover, for example ypea.operators.SBX(). A
    %                            code operator needs space="encoded" and works
    %                            on the whole codes. A native one
    %                            (NativeCrossover) needs space="native" and
    %                            replaces the default of the variable types it
    %                            lists (operators entries still come first).
    %                            Empty (the default) keeps blend crossover, or
    %                            the native defaults.
    %   mutation                 A ypea.operators.Mutation in place of the
    %                            Gaussian mutation, for example
    %                            ypea.operators.PolynomialMutation(), with the
    %                            same rules as crossover. mutation_prob still
    %                            sets the number of mutants, and
    %                            mutation_rate=0 still turns mutation off.
    %   pop_size                 Population size (default 100), and the common
    %                            settings of ypea.Algorithm.
    %
    %   References: D. E. Goldberg, "Genetic Algorithms in Search,
    %   Optimization, and Machine Learning", Addison-Wesley, 1989.
    %   L. J. Eshelman and J. D. Schaffer, "Real-coded genetic algorithms and
    %   interval-schemata", Foundations of Genetic Algorithms 2, Morgan
    %   Kaufmann, 1993 (blend crossover).

    properties (Constant)
        name = "Genetic Algorithm"
        short_name = "GA"
    end

    properties
        crossover_prob = 0.7
        crossover_inflation = 0.5
        mutation_prob = 0.3
        mutation_rate = 0.1
        mutation_step_size = 0.1
        mutation_step_size_damp = 0.99
        selection = "roulette"
        selection_pressure = 5
        tournament_size = 3
        space = "auto"
        operators = []
        crossover = []
        mutation = []
    end

    properties (Access = protected, Transient)
        sigma = []
        native = []
    end

    methods
        function obj = GA(varargin)
            obj@ypea.Algorithm(varargin{:});
        end

        function set.selection(obj, value)
            if ischar(value)
                value = string(value);
            end
            obj.selection = value;
        end

        function validate(obj)
            validate@ypea.Algorithm(obj);
            check = @ypea.internal.check;
            check(ypea.internal.is_real(obj.crossover_prob, 0), "crossover_prob must be nonnegative");
            check(ypea.internal.is_real(obj.mutation_prob, 0), "mutation_prob must be nonnegative");
            check(ypea.internal.is_real(obj.crossover_inflation, 0), "crossover_inflation must be nonnegative");
            check(ypea.internal.is_real(obj.mutation_rate, 0, 1), "mutation_rate must be in [0, 1]");
            check(ypea.internal.is_real(obj.mutation_step_size, 0), "mutation_step_size must be nonnegative");
            check(ypea.internal.is_real(obj.mutation_step_size_damp, 0) && obj.mutation_step_size_damp > 0, ...
                "mutation_step_size_damp must be positive");
            check(isstring(obj.selection) && isscalar(obj.selection) ...
                && any(obj.selection == ["roulette", "tournament", "random"]), ...
                "selection must be ""roulette"", ""tournament"" or ""random""");
            check(ypea.internal.is_real(obj.selection_pressure, 0), "selection_pressure must be nonnegative");
            check(ypea.internal.is_int(obj.tournament_size, 1), "tournament_size must be a positive integer");
            check(isscalar(string(obj.space)) && any(string(obj.space) == ["auto", "encoded", "native"]), ...
                "space must be ""auto"", ""encoded"" or ""native""");
            check(isempty(obj.operators) || isstruct(obj.operators), ...
                "operators must be a struct with one field per variable name, or empty");
            ypea.operators.check_operator(obj.crossover, "crossover", string(obj.space));
            ypea.operators.check_operator(obj.mutation, "mutation", string(obj.space));
        end
    end

    methods (Access = protected)
        function check_problem(obj, problem)
            space = ypea.operators.resolve_space(obj, problem);
            ypea.operators.check_operator(obj.crossover, "crossover", space, problem);
            ypea.operators.check_operator(obj.mutation, "mutation", space, problem);
        end

        function initialize(obj)
            obj.pop = obj.sorted(obj.initial_population());
            obj.sigma = obj.mutation_step_size;
            obj.native = [];
            obj.space_used = ypea.operators.resolve_space(obj, obj.problem);
            if obj.space_used == "native"
                obj.native = ypea.operators.NativeOperators(obj.problem, obj.operators, ...
                    "crossover", obj.crossover, "mutation", obj.mutation, "alpha", obj.crossover_inflation, ...
                    "rate", obj.mutation_rate, "sigma", obj.mutation_step_size);
            end
        end

        function idx = select(obj, count)
            %SELECT Indices of count parents from the current (sorted) population.
            n = length(obj.pop);
            switch obj.selection
                case "random"
                    idx = obj.rng.index(n, count, 1);
                case "roulette"
                    idx = obj.rng.choice(n, [count, 1], obj.selection_probs(obj.pop, obj.selection_pressure));
                otherwise
                    % tournament: the population is sorted, so the smallest index wins
                    idx = min(obj.rng.index(n, count, obj.tournament_size), [], 2);
            end
        end

        function [y1, y2] = blend_crossover(obj, x1, x2)
            %BLEND_CROSSOVER Blend crossover (BLX alpha) of code batches, the default.
            g = obj.crossover_inflation;
            a = obj.rng.uniform(-g, 1 + g, size(x1));
            y1 = a .* x1 + (1 - a) .* x2;
            y2 = a .* x2 + (1 - a) .* x1;
        end

        function y = mutate(obj, x)
            %MUTATE Gaussian mutation of code batches, the default.
            [n, d] = size(x);
            k = ceil(obj.mutation_rate * d);
            [~, cols] = sort(obj.rng.random(n, d), 2);
            cols = cols(:, 1:k);
            rows = repmat((1:n)', 1, k);
            y = x;
            where = sub2ind([n, d], rows, cols);
            y(where) = y(where) + obj.sigma * obj.rng.standard_normal(n, k);
        end

        function iterate(obj)
            n = obj.pop_size;
            % halves round up, and crossover makes an even number of children
            nc = 2 * floor(obj.crossover_prob * n / 2 + 0.5);
            nm = floor(obj.mutation_prob * n + 0.5);
            children = {};
            if nc > 0
                p = obj.select(nc);
                x1 = obj.pop.X(p(1:2:end), :);
                x2 = obj.pop.X(p(2:2:end), :);
                if ~isempty(obj.native)
                    out = obj.native.apply("crossover", {x1, x2}, obj.rng, @(a, b) obj.blend_pair(a, b));
                    y1 = out{1};
                    y2 = out{2};
                elseif ~isempty(obj.crossover)
                    [y1, y2] = obj.crossover.apply(x1, x2, obj.rng);
                else
                    [y1, y2] = obj.blend_crossover(x1, x2);
                end
                children{end + 1} = obj.evaluate([y1; y2]);
            end
            if nm > 0 && obj.mutation_rate > 0  % rate 0 would only make clones
                x = obj.pop.X(obj.rng.index(length(obj.pop), nm, 1), :);
                if ~isempty(obj.native)
                    obj.native.set_sigma(obj.sigma);
                    out = obj.native.apply("mutate", {x}, obj.rng, @(c) {obj.mutate(c)});
                    y = out{1};
                elseif ~isempty(obj.mutation)
                    y = obj.mutation.apply(x, obj.rng);
                else
                    y = obj.mutate(x);
                end
                children{end + 1} = obj.evaluate(y);
            end
            merged = ypea.Population.concat(obj.pop, children{:});
            merged = obj.sorted(merged);
            if length(merged) > n
                merged = merged.rows(1:n);
            end
            obj.pop = merged;
            obj.sigma = obj.sigma * obj.mutation_step_size_damp;
        end

        function c = blend_pair(obj, a, b)
            [y1, y2] = obj.blend_crossover(a, b);
            c = {y1, y2};
        end
    end
end
