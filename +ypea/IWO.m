classdef IWO < ypea.Algorithm
    %IWO Invasive Weed Optimization (Mehrabian and Lucas, 2006).
    %   Each weed spreads seeds around itself: the best weed gets
    %   max_seed_count seeds, the worst min_seed_count, and the others a
    %   number in between. Seeds are Gaussian with a standard deviation that
    %   shrinks over the run,
    %   (1 - u)^modulation_index * (step_size - final_step_size) + final_step_size,
    %   where u is the share of the run used (max_nfe, max_iter or max_time,
    %   whichever is largest). Weeds and seeds compete, and the best pop_size
    %   survive. Weeds with an infinite or NaN objective value get the fewest
    %   seeds.
    %
    %   Settings
    %   pop_size          Maximum population size (competitive exclusion
    %                     keeps the best ones, default 20).
    %   initial_pop_size  Number of weeds at the start (default 10).
    %   min_seed_count    Seeds produced by the worst weed (default 0).
    %   max_seed_count    Seeds produced by the best weed (default 5).
    %   step_size         Initial standard deviation of seed dispersal, in code
    %                     units (default 0.1).
    %   final_step_size   Standard deviation at the end of the run (default 0.001).
    %   modulation_index  Exponent of the step size schedule (default 3, the
    %                     paper's recommendation).
    %   fitness           "auto" (default), "paper" or "rank". "paper" sets the
    %                     seed count linearly from the worst to the best
    %                     objective value. "auto" does the same, but uses ranks
    %                     when the problem has constraints, because an
    %                     infeasible solution has no meaningful objective
    %                     value. "rank" always uses ranks.
    %   And the common settings of ypea.Algorithm.
    %
    %   Reference: A. R. Mehrabian and C. Lucas, "A novel numerical
    %   optimization algorithm inspired from weed colonization", Ecological
    %   Informatics 1(4), 2006, 355 to 366.

    properties (Constant)
        name = "Invasive Weed Optimization"
        short_name = "IWO"
    end

    properties
        initial_pop_size = 10
        min_seed_count = 0
        max_seed_count = 5
        step_size = 0.1
        final_step_size = 0.001
        modulation_index = 3
        fitness = "auto"
    end

    methods
        function obj = IWO(varargin)
            obj@ypea.Algorithm(varargin{:});
        end

        function validate(obj)
            validate@ypea.Algorithm(obj);
            check = @ypea.internal.check;
            check(ypea.internal.is_int(obj.initial_pop_size, 1), "initial_pop_size must be a positive integer");
            check(ypea.internal.is_int(obj.min_seed_count, 0) && ypea.internal.is_int(obj.max_seed_count, 1) ...
                && obj.min_seed_count <= obj.max_seed_count, "need 0 <= min_seed_count <= max_seed_count, max >= 1");
            check(ypea.internal.is_real(obj.step_size, 0) && ypea.internal.is_real(obj.final_step_size, 0), ...
                "step sizes must be nonnegative");
            check(ypea.internal.is_real(obj.modulation_index, 0), "modulation_index must be nonnegative");
            check(isscalar(string(obj.fitness)) && any(string(obj.fitness) == ["auto", "paper", "rank"]), ...
                "fitness must be one of ""auto"", ""paper"" or ""rank""");
        end
    end

    methods (Access = protected)
        function init_defaults(obj)
            obj.pop_size = 20;
        end

        function initialize(obj)
            obj.pop = obj.initial_population(obj.initial_pop_size);
        end

        function ratio = seed_ratio(obj)
            %SEED_RATIO For each weed, a number in [0, 1]: 0 for the worst weed, 1 for the best.
            mode = string(obj.fitness);
            n = length(obj.pop);
            if mode == "rank" || (mode == "auto" && obj.constrained)
                ratio = 1 - obj.ranks(obj.pop) / max(n - 1, 1);
                return
            end
            k = obj.min_keys(obj.pop);
            finite = isfinite(k);
            if ~any(finite)
                ratio = ones(n, 1);
                return
            end
            best = min(k(finite), [], 1);
            worst = max(k(finite), [], 1);
            if worst == best
                ratio = double(finite);
                return
            end
            % weeds with infinite or NaN values get the fewest seeds (ratio 0)
            ratio = zeros(n, 1);
            ratio(finite) = (worst - k(finite)) / (worst - best);
        end

        function s = step(obj)
            frac = 1 - obj.progress();
            s = frac ^ obj.modulation_index * (obj.step_size - obj.final_step_size) + obj.final_step_size;
        end

        function iterate(obj)
            smin = obj.min_seed_count;
            smax = obj.max_seed_count;
            counts = floor(smin + (smax - smin) * obj.seed_ratio());
            parents = repelem((1:length(obj.pop))', counts);
            if isempty(parents)
                merged = obj.pop;
            else
                X = obj.pop.X(parents, :) + obj.step() * obj.rng.standard_normal(numel(parents), obj.dim);
                merged = ypea.Population.concat(obj.pop, obj.evaluate(X));
            end
            merged = obj.sorted(merged);
            obj.pop = merged.rows(1:min(obj.pop_size, length(merged)));
        end
    end
end
