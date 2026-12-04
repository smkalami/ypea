classdef ABC < ypea.Algorithm
    %ABC Artificial Bee Colony (Karaboga, 2005, and Karaboga and Basturk, 2007).
    %   Each food source (one of pop_size solutions) has an employed bee. The
    %   bee changes one random component j of its source,
    %   v_j = x_j + phi (x_j - x_kj), where k is another random source and phi
    %   is uniform in [-max_acceleration, max_acceleration]. The source moves
    %   only if the new position is strictly better, as in Karaboga's
    %   reference code. Onlooker bees then pick sources in proportion to their
    %   fitness and search around them the same way. A source that fails to
    %   improve trial_limit times in a row is abandoned, and a scout bee
    %   replaces it with a random solution.
    %
    %   Settings
    %   pop_size          Number of food sources (the paper's SN, default 100).
    %   onlooker_count    Number of onlooker bees per iteration. Empty (the
    %                     default) means pop_size.
    %   max_acceleration  The limit a of the uniform factor phi in [-a, a]
    %                     (default 1).
    %   trial_limit       Abandonment limit. Empty (the default) means
    %                     onlooker_count * d, where d is the code size
    %                     (Karaboga 2005, Table 2).
    %   fitness           "auto" (default), "paper" or "rank". "paper" uses
    %                     1 / (1 + f) for f >= 0 and 1 + |f| for f < 0, with f
    %                     turned into "smaller is better" (the rule of
    %                     Karaboga's reference code). "auto" uses that formula
    %                     but switches to ranks when the problem has
    %                     constraints, since an infeasible solution has no
    %                     meaningful objective value. "rank" always uses ranks.
    %   And the common settings of ypea.Algorithm.
    %
    %   Unlike the paper, each bee phase is evaluated as one batch, from the
    %   sources as they were at its start.
    %
    %   References: Karaboga, D. (2005). An idea based on honey bee swarm for
    %   numerical optimization. Technical report TR06, Erciyes University.
    %   Karaboga, D. and Basturk, B. (2007). A powerful and efficient
    %   algorithm for numerical function optimization: artificial bee colony
    %   (ABC) algorithm. Journal of Global Optimization, 39, 459 to 471.

    properties (Constant)
        name = "Artificial Bee Colony"
        short_name = "ABC"
    end

    properties
        onlooker_count = []
        max_acceleration = 1
        trial_limit = []
        fitness = "auto"
    end

    properties (Access = protected, Transient)
        trials = []
        onlookers = []
        limit = []
    end

    methods
        function obj = ABC(varargin)
            obj@ypea.Algorithm(varargin{:});
        end

        function validate(obj)
            validate@ypea.Algorithm(obj);
            check = @ypea.internal.check;
            check(obj.pop_size >= 2, "ABC needs pop_size >= 2");
            check(isempty(obj.onlooker_count) || ypea.internal.is_int(obj.onlooker_count, 0), ...
                "onlooker_count must be a nonnegative integer or empty");
            check(ypea.internal.is_real(obj.max_acceleration, 0) && obj.max_acceleration > 0, ...
                "max_acceleration must be positive");
            check(isempty(obj.trial_limit) || ypea.internal.is_int(obj.trial_limit, 1), ...
                "trial_limit must be a positive integer or empty");
            check(isscalar(string(obj.fitness)) && any(string(obj.fitness) == ["auto", "paper", "rank"]), ...
                "fitness must be one of ""auto"", ""paper"" or ""rank""");
        end
    end

    methods (Access = protected)
        function initialize(obj)
            obj.pop = obj.initial_population();
            obj.trials = zeros(obj.pop_size, 1);
            obj.onlookers = obj.onlooker_count;
            if isempty(obj.onlookers)
                obj.onlookers = obj.pop_size;
            end
            % the paper's limit is SN * D (onlookers = SN). Without onlookers, use SN * D directly
            obj.limit = obj.trial_limit;
            if isempty(obj.limit)
                bees = obj.onlookers;
                if bees == 0
                    bees = obj.pop_size;
                end
                obj.limit = max(bees * obj.dim, 1);
            end
        end

        function p = probs(obj)
            %PROBS Onlooker selection probabilities of the food sources.
            mode = string(obj.fitness);
            if mode == "rank" || (mode == "auto" && obj.constrained)
                p = obj.selection_probs(obj.pop);
                return
            end
            k = obj.min_keys(obj.pop);
            fit = 1 - min(k, 0);
            nonneg = k >= 0;
            fit(nonneg) = 1 ./ (1 + k(nonneg));
            total = sum(fit, 1);
            if ~(isfinite(total) && total > 0)
                p = obj.selection_probs(obj.pop);
                return
            end
            p = fit / total;
        end

        function new = search(obj, src)
            %SEARCH Change one random component of each source in src (a column of indices).
            n = length(obj.pop);
            m = numel(src);
            k = obj.rng.index(n - 1, m, 1);
            k = k + (k >= src);   % a random partner other than the source itself
            j = obj.rng.index(obj.dim, m, 1);
            phi = obj.rng.uniform(-obj.max_acceleration, obj.max_acceleration, m, 1);
            X = obj.pop.X(src, :);
            at = sub2ind(size(X), (1:m)', j);
            partner = obj.pop.X(sub2ind(size(obj.pop.X), k, j));
            X(at) = X(at) + phi .* (X(at) - partner);
            new = obj.evaluate(X);
        end

        function iterate(obj)
            n = length(obj.pop);

            % employed bees
            new = obj.search((1:n)');
            improved = obj.better(new, obj.pop);
            obj.pop = obj.pop.replace(improved, new);
            obj.trials = obj.trials + 1;
            obj.trials(improved) = 0;

            % onlooker bees: each source keeps the best candidate its onlookers found
            if obj.onlookers > 0
                src = obj.rng.choice(n, [obj.onlookers, 1], obj.probs());
                new = obj.search(src);
                order = obj.argsort(new);
                [visited, first] = unique(src(order), "first");
                best = new.rows(order(first));
                improved = obj.better(best, obj.pop.rows(visited));
                rows = visited(improved);
                obj.pop = ypea.internal.set_rows(obj.pop, rows, best.rows(improved));
                obj.trials = obj.trials + accumarray(src, 1, [n, 1]);
                obj.trials(rows) = 0;
            end

            % scout bee: at most one per iteration
            [most, i] = max(obj.trials);
            if most >= obj.limit
                obj.pop = ypea.internal.set_rows(obj.pop, i, obj.random_population(1));
                obj.trials(i) = 0;
            end
        end
    end
end
