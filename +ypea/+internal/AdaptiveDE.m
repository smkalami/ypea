classdef (Abstract) AdaptiveDE < ypea.Algorithm
    %ADAPTIVEDE Shared core of JADE, SHADE and L-SHADE: DE/current-to-pbest/1/bin with an archive.
    %   Rules common to the three classes:
    %   - A trial vector replaces its parent when it is at least as good in
    %     SHADE and L-SHADE, and only when it is strictly better in JADE.
    %     It counts as a success (its F and CR are stored, and the parent
    %     goes to the archive) only when it is strictly better.
    %   - A trial component outside [0, 1] is set to the midpoint between
    %     the parent's component and the violated bound.
    %   - The pbest vector is drawn from the best max(2, round(p N))
    %     members (at most N), with halves rounded up.
    %   - Rows cut by the evaluation budget (infinite violation) never count
    %     as successes and never enter the archive.
    %   - Weights for the weighted means (SHADE, L-SHADE) are
    %     |f_parent - f_trial| on the "smaller is better" objective when both
    %     are feasible and finite, and |v_parent - v_trial| on the constraint
    %     violation otherwise. When the weights sum to zero or are not
    %     finite, all successes get equal weights.
    %   - When no trial vector succeeds in an iteration, the memory is left
    %     unchanged.

    properties (Access = protected, Transient)
        archive_X = []
    end

    methods
        function obj = AdaptiveDE(varargin)
            obj@ypea.Algorithm(varargin{:});
        end

        function validate(obj)
            validate@ypea.Algorithm(obj);
            ypea.internal.check(isempty(obj.pop_size) || obj.pop_size >= 4, "pop_size must be at least 4");
        end
    end

    methods (Static)
        function w = success_weights(fo, fn, vo, vn)
            %SUCCESS_WEIGHTS Weights of the successes from the parents' and trials' keys and violations (columns).
            use_f = (vo <= 0) & (vn <= 0) & isfinite(fo) & isfinite(fn);
            d = abs(vo - vn);
            d(use_f) = abs(fo(use_f) - fn(use_f));
            % a finite trial that beat a non-finite parent made the largest improvement
            leap = (vo <= 0) & (vn <= 0) & ~isfinite(fo) & isfinite(fn);
            finite = d(~leap & isfinite(d));
            if ~isempty(finite) && max(finite, [], 1) > 0
                d(leap) = max(finite, [], 1);
            else
                d(leap) = 1;
            end
            s = sum(d, 1);
            if ~(isfinite(s) && s > 0)
                w = repmat(1 / numel(d), numel(d), 1);
            else
                w = d / s;
            end
        end
    end

    methods (Abstract, Access = protected)
        init_memory(obj)
        [F, CR] = sample(obj, n)          % F and CR for n trial vectors (columns)
        p = p_rates(obj, n)               % pbest rates (column)
        update_memory(obj, s_f, s_cr, w)
        m = archive_size(obj, n)
    end

    methods (Access = protected)
        function tf = strict_replacement(~)
            tf = false;   % JADE keeps the parent on ties
        end

        function n = initial_size(obj)
            n = obj.pop_size;
        end

        function resize(obj) %#ok<MANU>
            %RESIZE Change the population size after selection (L-SHADE).
        end

        function F = cauchy_f(obj, loc)
            %CAUCHY_F F ~ Cauchy(loc, 0.1), drawn again while F <= 0, and truncated to 1.
            F = loc + 0.1 * obj.rng.standard_cauchy(numel(loc), 1);
            bad = F <= 0;
            while any(bad)
                F(bad) = loc(bad) + 0.1 * obj.rng.standard_cauchy(sum(bad), 1);
                bad = F <= 0;
            end
            F = min(F, 1);
        end

        function CR = normal_cr(obj, loc)
            %NORMAL_CR CR ~ N(loc, 0.1), clipped to [0, 1].
            CR = min(max(loc + 0.1 * obj.rng.standard_normal(numel(loc), 1), 0), 1);
        end

        function trim_archive(obj, size_)
            m = size(obj.archive_X, 1);
            if m > size_
                keep = obj.rng.permutation(m);
                obj.archive_X = obj.archive_X(sort(keep(1:size_)), :);
            end
        end

        function initialize(obj)
            obj.pop = obj.initial_population(obj.initial_size());
            obj.archive_X = zeros(0, obj.dim);
            obj.init_memory();
        end

        function iterate(obj)
            X = obj.pop.X;
            [n, d] = size(X);
            rows = (1:n)';
            [F, CR] = obj.sample(n);

            top = min(max(floor(obj.p_rates(n) * n + 0.5), 2), n);
            order = obj.argsort(obj.pop);
            pbest = order(floor(obj.rng.random(n, 1) .* top) + 1);
            r1 = mod(rows + obj.rng.integers(0, n - 1, n, 1), n) + 1;  % never equal to i
            pool = [X; obj.archive_X];
            m = size(pool, 1);
            r2 = obj.rng.index(m, n, 1);
            bad = (r2 == rows) | (r2 == r1);
            while any(bad)
                r2(bad) = obj.rng.index(m, sum(bad), 1);
                bad = (r2 == rows) | (r2 == r1);
            end

            v = X + F .* (X(pbest, :) - X) + F .* (X(r1, :) - pool(r2, :));
            low = v < 0;
            v(low) = X(low) / 2;
            high = v > 1;
            v(high) = (X(high) + 1) / 2;
            mask = obj.rng.random(n, d) < CR;
            mask(sub2ind([n, d], rows, obj.rng.index(d, n, 1))) = true;
            trial = X;
            trial(mask) = v(mask);
            new = obj.evaluate(trial);

            valid = isfinite(new.V);
            success = obj.better(new, obj.pop) & valid;
            if any(success)
                obj.archive_X = [obj.archive_X; X(success, :)];
                old = obj.pop.rows(success);
                won = new.rows(success);
                w = ypea.internal.AdaptiveDE.success_weights(obj.min_keys(old), obj.min_keys(won), old.V, won.V);
                obj.update_memory(F(success), CR(success), w);
            end
            if obj.strict_replacement()
                keep = obj.better(new, obj.pop);
            else
                keep = obj.no_worse(new, obj.pop);
            end
            obj.pop = obj.pop.replace(keep & valid, new);
            obj.resize();
            obj.trim_archive(obj.archive_size(length(obj.pop)));
        end
    end
end
