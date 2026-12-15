classdef Front
    %FRONT The non-dominated solutions of a multi-objective run (Result.front).
    %   positions is k x code_size, obj_values k x n_obj and violations k x 1.
    %   solutions holds the k decoded solutions (a struct array). The rows
    %   are sorted by the first objective (then the second, and so on), best
    %   first. front.at(i) gives a ypea.Individual whose obj_value is a row.
    %   sense holds "min" or "max" for each objective ([] means all are
    %   minimized).
    %
    %   knee(), compromise() and by_weights(weights) each choose one solution
    %   and return its index, so front.at(front.knee()) is that solution. They
    %   work on normalized objectives: 0 is the best value of an objective on
    %   the front and 1 its worst.

    properties
        positions  % codes, one row per solution (k x code_size)
        obj_values  % objective values, k x n_obj
        violations  % total constraint violations, k x 1
        solutions  % the decoded solutions, a struct array
        sense = []  % "min" or "max" for each objective, or [] when all are minimized
    end

    properties (Dependent)
        feasible  % true for each feasible solution
    end

    methods
        function obj = Front(positions, obj_values, violations, solutions, sense)
            if nargin == 0
                return
            end
            obj.positions = positions;
            obj.obj_values = obj_values;
            obj.violations = violations;
            obj.solutions = solutions;
            if nargin >= 5
                obj.sense = sense;
            end
        end

        function n = length(obj)
            n = numel(obj.violations);
        end

        function ind = at(obj, i)
            %AT The i-th solution as a ypea.Individual.
            ind = ypea.Individual(obj.positions(i, :), obj.solutions(i), obj.obj_values(i, :), obj.violations(i));
        end

        function tf = get.feasible(obj)
            tf = obj.violations <= 0;
        end

        function n = normalized(obj)
            %NORMALIZED The objective values scaled to [0, 1] per objective, k x n_obj.
            %   0 is the best value on the front and 1 the worst. An objective with
            %   one value on the front is 0.
            if obj.length() == 0
                error("ypea:settings", "the front is empty");
            end
            f = double(obj.obj_values);
            if ~isempty(obj.sense)
                sign = ones(1, size(f, 2));
                sign(string(obj.sense) == "max") = -1;
                f = f .* sign;
            end
            lo = min(f, [], 1);
            span = max(f, [], 1) - lo;
            span(span <= 0) = 1;
            n = (f - lo) ./ span;
        end

        function i = knee(obj)
            %KNEE Index of the knee point: the solution with the smallest sum of normalized objectives.
            %   It lies farthest below the hyperplane through the worst value of each
            %   objective, which for two objectives is the line through the two ends
            %   of the front (Das 1999). Near it, a small gain in one objective costs
            %   a large loss in another. The first of equal solutions is taken.
            %
            %   Das, I. (1999). On characterizing the "knee" of the Pareto curve based
            %   on normal-boundary intersection. Structural Optimization, 18, 107 to 115.
            [~, i] = min(sum(obj.normalized(), 2));
        end

        function i = compromise(obj)
            %COMPROMISE Index of the solution closest to the ideal point.
            %   The Euclidean distance on normalized objectives to the ideal point,
            %   which has the best value of every objective (Zeleny 1973). The first
            %   of equal solutions is taken.
            %
            %   Zeleny, M. (1973). Compromise programming. In Multiple Criteria
            %   Decision Making, University of South Carolina Press, 262 to 301.
            [~, i] = min(sum(obj.normalized() .^ 2, 2));
        end

        function w = pseudo_weights(obj)
            %PSEUDO_WEIGHTS The pseudo weights of each solution (Deb 2001), k x n_obj.
            %   How much each solution favors each objective: (1 - normalized) scaled
            %   so that each row sums to 1. A solution that is worst in every
            %   objective gets equal weights.
            %
            %   Deb, K. (2001). Multi-Objective Optimization using Evolutionary
            %   Algorithms. Wiley.
            w = 1 - obj.normalized();
            total = sum(w, 2);
            zero = total <= 0;
            total(zero) = 1;
            w = w ./ total;
            w(zero, :) = 1 / size(w, 2);
        end

        function i = by_weights(obj, weights)
            %BY_WEIGHTS Index of the solution whose pseudo weights are closest to weights.
            %   weights holds one non-negative importance per objective, scaled to sum
            %   1; the distance is the sum of absolute differences.
            %   front.by_weights([3 1]) favors the first objective.
            w = double(weights(:)');
            pw = obj.pseudo_weights();
            if numel(w) ~= size(pw, 2) || any(w < 0) || ~(sum(w) > 0)
                error("ypea:settings", "weights must be %d non-negative numbers, not all zero", size(pw, 2));
            end
            [~, i] = min(sum(abs(pw - w / sum(w)), 2));
        end
    end
end
