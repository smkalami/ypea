classdef Evaluations
    %EVALUATIONS Every evaluated solution of a run, in evaluation order.
    %   nfe is the evaluation number of each row (1, 2, ...), positions the
    %   codes, obj_values the objective values and violations the total
    %   constraint violations. Non-finite objective values are stored as the
    %   worst value, as the run saw them. Use rows(idx) to filter or sort, and
    %   problem.decode(ev.positions) to decode.

    properties
        nfe  % evaluation number of each row (1, 2, ...)
        positions  % codes, one row per evaluated solution
        obj_values  % objective values (non-finite ones stored as the worst value)
        violations  % total constraint violations
    end

    properties (Dependent)
        feasible  % true for each row whose violation is 0
    end

    methods
        function obj = Evaluations(nfe, positions, obj_values, violations)
            if nargin == 0
                return
            end
            obj.nfe = nfe;
            obj.positions = positions;
            obj.obj_values = obj_values;
            obj.violations = violations;
        end

        function n = length(obj)
            n = numel(obj.nfe);
        end

        function e = rows(obj, idx)
            %ROWS The evaluations at idx (indices or a logical mask).
            e = ypea.Evaluations(obj.nfe(idx), obj.positions(idx, :), obj.obj_values(idx, :), ...
                obj.violations(idx));
        end

        function d = to_dict(obj)
            %TO_DICT Plain data of every field, ready for jsonencode.
            d = ypea.internal.plain(struct("nfe", obj.nfe, "positions", obj.positions, ...
                "obj_values", obj.obj_values, "violations", obj.violations));
        end

        function tf = get.feasible(obj)
            tf = obj.violations <= 0;
        end
    end
end
