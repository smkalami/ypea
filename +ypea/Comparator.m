classdef Comparator
    %COMPARATOR Compares solutions by the sense of the objectives and the constraint handling.
    %   This is the only code that knows about min or max and constraints.
    %   Solutions are compared by two keys, both minimized, in order:
    %
    %   "feasibility" (Deb 2000): first the total constraint violation,
    %   then the objective. A feasible solution beats an infeasible one.
    %   "penalty": first the penalized objective f + penalty * violation,
    %   then the violation.
    %
    %   F has one row per solution (n x 1 with one objective), V is n x 1.

    properties (SetAccess = private)
        sense                % "min" or "max", or a string array with one per objective
        sign                 % 1 or -1, or a row with one per objective
        n_obj                % number of objectives
        constraint_handling  % "feasibility" or "penalty"
        penalty              % penalty coefficient
    end

    methods
        function obj = Comparator(sense, constraint_handling, penalty)
            if nargin < 1 || isempty(sense)
                sense = "min";
            end
            if nargin < 2 || isempty(constraint_handling)
                constraint_handling = "feasibility";
            end
            if nargin < 3 || isempty(penalty)
                penalty = 1e6;
            end
            senses = ypea.Comparator.parse_sense(sense);
            obj.n_obj = numel(senses);
            obj.sense = senses;
            obj.sign = ones(1, obj.n_obj);
            obj.sign(senses == "max") = -1;
            constraint_handling = string(constraint_handling);
            if ~any(constraint_handling == ["feasibility", "penalty"])
                error("ypea:problem", "constraints must be ""feasibility"" or ""penalty"".");
            end
            obj.constraint_handling = constraint_handling;
            obj.penalty = double(penalty);
            if ~(isscalar(obj.penalty) && obj.penalty >= 0)
                error("ypea:problem", "penalty must be nonnegative.");
            end
        end

        function w = worst_value(obj)
            %WORST_VALUE The worst objective value: a number, or a row with one per objective.
            w = obj.sign * Inf;
        end

        function [p, s] = keys(obj, F, V)
            %KEYS (primary, secondary) keys to minimize, as columns.
            obj.single("keys");
            f = obj.sign * F(:, 1);
            V = V(:);
            if obj.constraint_handling == "feasibility"
                p = V;
                s = f;
            else
                p = f + obj.penalty * V;
                p(isnan(p)) = Inf;
                s = V;
            end
        end

        function tf = better(obj, F1, V1, F2, V2)
            %BETTER Element-wise: is solution 1 strictly better than solution 2?
            %   One row of either side is compared with every row of the other.
            [p1, s1] = obj.keys(F1, V1);
            [p2, s2] = obj.keys(F2, V2);
            tf = (p1 < p2) | ((p1 == p2) & (s1 < s2));
        end

        function idx = argsort(obj, F, V)
            %ARGSORT Indices from best to worst. Stable, so ties keep their order.
            [p, s] = obj.keys(F, V);
            [~, idx] = sortrows([p, s]);
        end

        function r = ranks(obj, F, V)
            %RANKS Rank of each solution, 0 for the best. Tied solutions share the lowest rank.
            [p, s] = obj.keys(F, V);
            [sorted, order] = sortrows([p, s]);
            n = numel(order);
            same = false(n, 1);
            same(2:end) = all(sorted(2:end, :) == sorted(1:end - 1, :), 2);
            first = (0:n - 1)';
            first(same) = 0;
            first = cummax(first);
            r = zeros(n, 1);
            r(order) = first;
        end

        function tf = reached(obj, F, V, target)
            %REACHED True for feasible solutions at least as good as target.
            obj.single("target");
            tf = (V(:) <= 0) & (obj.sign * F(:, 1) <= obj.sign * target);
        end
    end

    methods  % several objectives (these work for one objective too)
        function tf = dominates(obj, F1, V1, F2, V2, rule)
            %DOMINATES Element-wise: does solution 1 dominate solution 2? One row of
            %   either side is compared with every row of the other. F has one row per
            %   solution (n x n_obj), V is n x 1. rule is the constraint handling,
            %   "feasibility" or "penalty", by default the comparator's own.
            %
            %   "feasibility" (constrained domination, Deb et al. 2002): a feasible
            %   solution dominates an infeasible one, an infeasible one dominates another
            %   with a larger violation, and two feasible ones are compared by Pareto
            %   dominance. Two infeasible solutions with exactly the same violation are
            %   also compared by Pareto dominance (the paper leaves both non-dominated).
            %   "penalty": Pareto dominance of the penalized objectives f + penalty * v
            %   (each objective turned into minimization first). Equal penalized
            %   objectives are decided by the lower violation.
            %
            %   With one objective both rules give the same answer as better.
            if nargin < 6
                rule = obj.constraint_handling;
            end
            tf = obj.compare(F1, V1, F2, V2, rule, false);
        end

        function D = dominance(obj, F1, V1, F2, V2, rule)
            %DOMINANCE D(i, j) is true when row i of set 1 dominates row j of set 2.
            if nargin < 6
                rule = obj.constraint_handling;
            end
            D = obj.compare(F1, V1, F2, V2, rule, true);
        end

        function r = nondominated_sort(obj, F, V, rule)
            %NONDOMINATED_SORT Fast non-dominated sorting (Deb et al. 2002), a column.
            %   The front of each solution: 0 for the solutions that no other one
            %   dominates, 1 for those dominated only by solutions of front 0, and so
            %   on. Uses memory for an n by n matrix.
            if nargin < 4
                rule = obj.constraint_handling;
            end
            n = numel(V);
            dom = obj.dominance(F, V, F, V, rule);
            count = sum(dom, 1)';
            r = -ones(n, 1);
            front = find(count == 0);
            k = 0;
            while ~isempty(front)
                r(front) = k;
                count(front) = -1;
                count = count - sum(dom(front, :), 1)';
                front = find(count == 0);
                k = k + 1;
            end
        end

        function d = crowding_distance(obj, F, ranks) %#ok<INUSL>
            %CROWDING_DISTANCE Crowding distance of Deb et al. (2002), a column,
            %   computed within each front (all solutions form one front when ranks
            %   is omitted). Larger means less crowded.
            %
            %   For each objective, the front is sorted by that objective, the two
            %   boundary solutions get an infinite distance, and every other solution
            %   adds the gap between its two neighbors divided by the range of that
            %   objective in the front. A front of one or two solutions gets infinite
            %   distances, and an objective with no range adds nothing. The sort is
            %   stable, so of two equal values the first one comes first.
            F = double(F);
            n = size(F, 1);
            d = zeros(n, 1);
            if nargin < 3 || isempty(ranks)
                groups = {(1:n)'};
            else
                ranks = ranks(:);
                levels = unique(ranks);
                groups = arrayfun(@(r) find(ranks == r), levels, "UniformOutput", false);
            end
            for g = 1:numel(groups)
                idx = groups{g};
                if numel(idx) <= 2
                    d(idx) = Inf;
                    continue
                end
                f = F(idx, :);
                dist = zeros(numel(idx), 1);
                for k = 1:size(f, 2)
                    [v, o] = sort(f(:, k));  % stable
                    span = v(end) - v(1);
                    if ~(span > 0)  % equal values (or NaN): no boundary and no gaps
                        continue
                    end
                    if isfinite(span)
                        dist(o(2:end - 1)) = dist(o(2:end - 1)) + (v(3:end) - v(1:end - 2)) / span;
                    end
                    dist(o(1)) = Inf;
                    dist(o(end)) = Inf;
                end
                d(idx) = dist;
            end
        end
    end

    methods (Access = private)
        function tf = compare(obj, F1, V1, F2, V2, rule, pairwise)
            % dominance, element-wise or as an n1 x n2 matrix (pairwise)
            V1 = double(V1(:));
            V2 = double(V2(:));
            a = obj.sign .* double(F1);
            b = obj.sign .* double(F2);
            if pairwise  % columns against rows
                V2 = V2';
            end
            if rule == "feasibility"
                tf = (V1 < V2) | ((V1 == V2) & ypea.Comparator.pareto(a, b, pairwise));
                return
            end
            a = a + obj.penalty * V1;
            b = b + obj.penalty * V2(:);
            a(isnan(a)) = Inf;
            b(isnan(b)) = Inf;
            tf = ypea.Comparator.pareto(a, b, pairwise) | (ypea.Comparator.equal(a, b, pairwise) & (V1 < V2));
        end

        function single(obj, what)
            if obj.n_obj > 1
                error("ypea:comparator", "%s needs a single objective.", what);
            end
        end
    end

    methods (Static, Access = private)
        function tf = pareto(a, b, pairwise)
            % does a Pareto dominate b (both minimized)? one objective at a time
            if pairwise
                le = a(:, 1) <= b(:, 1)';
                lt = a(:, 1) < b(:, 1)';
                for k = 2:size(a, 2)
                    le = le & (a(:, k) <= b(:, k)');
                    lt = lt | (a(:, k) < b(:, k)');
                end
            else
                le = a(:, 1) <= b(:, 1);
                lt = a(:, 1) < b(:, 1);
                for k = 2:size(a, 2)
                    le = le & (a(:, k) <= b(:, k));
                    lt = lt | (a(:, k) < b(:, k));
                end
            end
            tf = le & lt;
        end

        function tf = equal(a, b, pairwise)
            % are all objectives equal?
            if pairwise
                tf = a(:, 1) == b(:, 1)';
                for k = 2:size(a, 2)
                    tf = tf & (a(:, k) == b(:, k)');
                end
            else
                tf = a(:, 1) == b(:, 1);
                for k = 2:size(a, 2)
                    tf = tf & (a(:, k) == b(:, k));
                end
            end
        end
    end

    methods (Static)
        function senses = parse_sense(sense)
            %PARSE_SENSE "min" or "max" for each entry ("minimize" and "maximize" also work).
            senses = lower(string(sense));
            senses = senses(:)';
            if isempty(senses)
                error("ypea:problem", "sense must be ""min"", ""max"" or a list of them.");
            end
            for k = 1:numel(senses)
                if any(senses(k) == ["min", "minimize", "minimization"])
                    senses(k) = "min";
                elseif any(senses(k) == ["max", "maximize", "maximization"])
                    senses(k) = "max";
                else
                    error("ypea:problem", "sense must be ""min"" or ""max"", got ""%s"".", senses(k));
                end
            end
        end
    end
end
