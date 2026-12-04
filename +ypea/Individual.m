classdef Individual
    %INDIVIDUAL One solution: its codes, decoded solution, objective value and constraint violation.

    properties
        position   % codes in [0, 1], a row
        solution   % the decoded solution, a struct with one field per variable
        obj_value  % objective value (a row with several objectives)
        violation = 0  % total constraint violation, 0 when feasible
    end

    properties (Dependent)
        feasible  % true when the violation is 0
    end

    methods
        function obj = Individual(position, solution, obj_value, violation)
            if nargin == 0
                return
            end
            obj.position = position;
            obj.solution = solution;
            obj.obj_value = obj_value;
            if nargin >= 4
                obj.violation = violation;
            end
        end

        function tf = get.feasible(obj)
            tf = obj.violation <= 0;
        end
    end
end
