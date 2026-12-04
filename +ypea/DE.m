classdef DE < ypea.Algorithm
    %DE Differential Evolution (Storn and Price, 1995 and 1997).
    %   Each trial vector mixes a mutant (a base vector plus F times the
    %   difference of random vectors) with its target, and replaces the
    %   target when it is at least as good. All trial vectors of an
    %   iteration are built from the same population.
    %
    %   alg = ypea.DE(name=value, ...) or ypea.DE("DE/best/2/bin", name=value, ...)
    %
    %   Settings
    %   strategy            Short form like "DE/best/2/bin". Sets base_vector,
    %                       diff_vectors_count and crossover_method.
    %   base_vector         "rand" (default), "best", "current-to-best" or
    %                       "rand-to-best". "target-to-best" is another name for
    %                       "current-to-best". The pull toward the best vector
    %                       uses the scale factor F.
    %   diff_vectors_count  Number of difference vectors (default 1).
    %   crossover_method    "bin" (default) or "exp".
    %   crossover_prob      Crossover rate CR (default 0.9). Price, Storn and
    %                       Lampinen (2005, p. 166) advise 0.2 for separable
    %                       functions and 0.9 or 0.95 when the variables depend
    %                       on each other. 0.9 was chosen on benchmark tests.
    %   beta_min, beta_max  The scale factor is drawn uniformly from
    %                       [beta_min, beta_max] for every component (jitter).
    %                       The default is the fixed F = 0.5 of Storn and Price.
    %                       For example, beta_min=0.2, beta_max=0.9 draws F per
    %                       component from [0.2, 0.9]. The same book suggests F
    %                       of 0.8 or more with CR 0.9, but that converges too
    %                       slowly for short budgets, so raise F only for long runs.
    %   pop_size            Population size (default 100), and the common
    %                       settings of ypea.Algorithm.
    %
    %   In exponential crossover, the number of copied components L is 1 to d
    %   with P(L >= v) = CR^(v - 1).
    %
    %   References: R. Storn and K. Price, "Differential evolution: a simple
    %   and efficient heuristic for global optimization over continuous
    %   spaces", Journal of Global Optimization 11, 1997. K. V. Price,
    %   R. M. Storn and J. A. Lampinen, "Differential Evolution: A Practical
    %   Approach to Global Optimization", Springer, 2005.
    %
    %   Example:
    %       result = ypea.DE(max_nfe=20000).solve(problem, seed=1);

    properties (Constant)
        name = "Differential Evolution"
        short_name = "DE"
    end

    properties
        base_vector = "rand"
        diff_vectors_count = 1
        crossover_method = "bin"
        crossover_prob = 0.9
        beta_min = 0.5
        beta_max = 0.5
    end

    properties (Dependent)
        strategy  % "DE/base/k/crossover"
    end

    properties (Constant, Hidden)
        base_names = ["rand", "best", "current-to-best", "target-to-best", "rand-to-best"]
        base_values = ["rand", "best", "current-to-best", "current-to-best", "rand-to-best"]
        crossover_names = ["bin", "binomial", "exp", "exponential"]
        crossover_values = ["bin", "bin", "exp", "exp"]
    end

    methods
        function obj = DE(varargin)
            args = ypea.DE.expand_strategy(varargin);
            obj@ypea.Algorithm(args{:});
        end

        function s = get.strategy(obj)
            s = sprintf("DE/%s/%d/%s", obj.base_vector, obj.diff_vectors_count, obj.crossover_method);
        end

        function set.strategy(obj, value)
            [obj.base_vector, obj.diff_vectors_count, obj.crossover_method] = ypea.DE.parse_strategy(value);
        end

        function p = params(obj)
            %PARAMS The settings, with strategy first as in Python (it sums up three of them).
            p = params@ypea.Algorithm(obj);
            p = cell2struct([{obj.strategy}; struct2cell(p)], ["strategy"; fieldnames(p)], 1);
        end

        function validate(obj)
            validate@ypea.Algorithm(obj);
            check = @ypea.internal.check;
            check(isscalar(string(obj.base_vector)) && any(string(obj.base_vector) == ypea.DE.base_values), ...
                sprintf("unknown base_vector ""%s""", string(obj.base_vector)));
            check(isscalar(string(obj.crossover_method)) && any(string(obj.crossover_method) == ["bin", "exp"]), ...
                "crossover_method must be ""bin"" or ""exp""");
            check(ypea.internal.is_int(obj.diff_vectors_count, 1), "diff_vectors_count must be a positive integer");
            check(ypea.internal.is_real(obj.crossover_prob, 0, 1), "crossover_prob must be in [0, 1]");
            check(ypea.internal.is_real(obj.beta_min, 0) && ypea.internal.is_real(obj.beta_max, 0) ...
                && obj.beta_min <= obj.beta_max, "need 0 <= beta_min <= beta_max");
            need = 2 * obj.diff_vectors_count + any(string(obj.base_vector) == ["rand", "rand-to-best"]) + 1;
            check(obj.pop_size >= need, sprintf("%s needs pop_size >= %d", obj.strategy, need));
        end
    end

    methods (Static)
        function [base, k, cx] = parse_strategy(text)
            %PARSE_STRATEGY Parse "DE/base/k/crossover". Missing parts default to "DE/rand/1/bin".
            t = lower(replace(replace(string(text), "\", "/"), " ", ""));
            parts = split(t, "/")';
            parts = parts(parts ~= "");
            if ~isempty(parts) && parts(1) == "de"
                parts = parts(2:end);
            end
            base = "rand";
            k = 1;
            cx = "bin";
            for p = parts
                if all(isstrprop(p, "digit"))
                    k = str2double(p);
                elseif any(p == ypea.DE.base_names)
                    base = ypea.DE.base_values(p == ypea.DE.base_names);
                elseif any(p == ypea.DE.crossover_names)
                    cx = ypea.DE.crossover_values(p == ypea.DE.crossover_names);
                else
                    error("ypea:settings", "unknown part ""%s"" in DE strategy ""%s""", p, string(text));
                end
            end
        end
    end

    methods (Static, Access = private)
        function args = expand_strategy(args)
            % turn a leading strategy text or strategy=... into its three settings
            strategy = [];
            if mod(numel(args), 2) == 1
                strategy = args{1};
                args = args(2:end);
            end
            [args, found] = ypea.operators.PermutationOperators.take(args, "strategy");
            if isfield(found, "strategy")
                strategy = found.strategy;
            end
            names = ["base_vector", "diff_vectors_count", "crossover_method"];
            [args, given] = ypea.operators.PermutationOperators.take(args, names);
            if isfield(given, "base_vector")
                given.base_vector = ypea.DE.alias(given.base_vector, ypea.DE.base_names, ypea.DE.base_values);
            end
            if isfield(given, "crossover_method")
                given.crossover_method = ypea.DE.alias(given.crossover_method, ypea.DE.crossover_names, ...
                    ypea.DE.crossover_values);
            end
            if ~isempty(strategy)
                [base, k, cx] = ypea.DE.parse_strategy(strategy);
                parsed = struct("base_vector", base, "diff_vectors_count", k, "crossover_method", cx);
                defaults = struct("base_vector", "rand", "diff_vectors_count", 1, "crossover_method", "bin");
                for name = names
                    if isfield(given, name) && ~isequal(given.(name), defaults.(name)) ...
                            && ~isequal(given.(name), parsed.(name))
                        error("ypea:settings", "strategy ""%s"" disagrees with %s=%s: give one or the other", ...
                            string(strategy), name, string(given.(name)));
                    end
                end
                given = parsed;
            end
            for name = string(fieldnames(given))'
                args = [args, {name, given.(name)}]; %#ok<AGROW>
            end
        end

        function v = alias(v, names, values)
            % text comes back as a string, so isequal compares it with the strings above
            if (ischar(v) || isstring(v)) && isscalar(string(v))
                v = string(v);
                if any(v == names)
                    v = values(v == names);
                end
            end
        end
    end

    methods (Access = protected)
        function initialize(obj)
            obj.pop = obj.initial_population();
        end

        function b = beta(obj, n, d)
            b = obj.rng.uniform(obj.beta_min, obj.beta_max, n, d);
        end

        function iterate(obj)
            X = obj.pop.X;
            [n, d] = size(X);
            k = obj.diff_vectors_count;
            uses_rand = any(obj.base_vector == ["rand", "rand-to-best"]);
            % distinct random partners for every target, none equal to the target itself
            keys = obj.rng.random(n, n);
            keys(1:n + 1:end) = Inf;
            [~, idx] = sort(keys, 2);
            idx = idx(:, 1:2 * k + uses_rand);

            best = obj.best.X;
            switch obj.base_vector
                case "rand"
                    base = X(idx(:, 1), :);
                case "best"
                    base = repmat(best, n, 1);
                case "current-to-best"
                    base = X + obj.beta(n, d) .* (best - X);
                otherwise  % rand-to-best
                    r = X(idx(:, 1), :);
                    base = r + obj.beta(n, d) .* (best - r);
            end
            diffs = idx(:, 1 + uses_rand:end);
            mutant = base;
            for j = 1:k
                mutant = mutant + obj.beta(n, d) .* (X(diffs(:, 2 * j - 1), :) - X(diffs(:, 2 * j), :));
            end

            mask = obj.crossover_mask(n, d);
            trial = X;
            trial(mask) = mutant(mask);
            new = obj.evaluate(trial);
            obj.pop = obj.pop.replace(obj.no_worse(new, obj.pop), new);
        end

        function mask = crossover_mask(obj, n, d)
            cr = obj.crossover_prob;
            if obj.crossover_method == "bin"
                mask = obj.rng.random(n, d) <= cr;
                mask(sub2ind([n, d], (1:n)', obj.rng.index(d, n, 1))) = true;
                return
            end
            % exponential: from a random start, copy L consecutive components (cyclic), where
            % L is 1 plus the number of successes before the first failure, at most d
            start = obj.rng.integers(0, d, n, 1);
            if cr >= 1
                len = repmat(d, n, 1);
            else
                len = min(obj.rng.geometric(1 - cr, n, 1), d);
            end
            offset = mod((0:d - 1) - start, d);
            mask = offset < len;
        end
    end
end
