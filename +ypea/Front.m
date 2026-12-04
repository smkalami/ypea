classdef Front
    %FRONT The non-dominated solutions of a multi-objective run (Result.front).
    %   positions is k x code_size, obj_values k x n_obj and violations k x 1.
    %   solutions holds the k decoded solutions (a struct array). The rows
    %   are sorted by the first objective (then the second, and so on), best
    %   first. front.at(i) gives a ypea.Individual whose obj_value is a row.

    properties
        positions  % codes, one row per solution (k x code_size)
        obj_values  % objective values, k x n_obj
        violations  % total constraint violations, k x 1
        solutions  % the decoded solutions, a struct array
    end

    properties (Dependent)
        feasible  % true for each feasible solution
    end

    methods
        function obj = Front(positions, obj_values, violations, solutions)
            if nargin == 0
                return
            end
            obj.positions = positions;
            obj.obj_values = obj_values;
            obj.violations = violations;
            obj.solutions = solutions;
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
    end
end
