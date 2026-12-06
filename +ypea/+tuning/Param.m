classdef Param
    %PARAM One tunable setting. Build it with ypea.tuning.real, ypea.tuning.integer or
    %   ypea.tuning.categorical.
    %
    %   kind    "real", "int" or "cat"
    %   low     typical range for tuning, low to high, both included
    %   high
    %   log     sample on a log scale (needs low > 0)
    %   values  the choices of a categorical setting (a cell row)
    %   valid   [lowest, highest] value that the algorithm accepts, -Inf or Inf for no
    %           limit. For documentation and checks: tuning never leaves [low, high].

    properties (SetAccess = private)
        kind
        low = []
        high = []
        log = false
        values = {}
        valid = [-Inf, Inf]
    end

    methods
        function obj = Param(kind, low, high, log, values, valid)
            obj.kind = string(kind);
            if obj.kind == "cat"
                ypea.internal.check(~isempty(values), "a categorical setting needs at least one value");
                obj.values = values;
                return
            end
            ypea.internal.check(any(obj.kind == ["real", "int"]) && low <= high, ...
                "need kind ""real"" or ""int"" and low <= high");
            ypea.internal.check(~log || low > 0, "a log scale needs low > 0");
            obj.low = low;
            obj.high = high;
            obj.log = logical(log);
            obj.valid = valid;
        end

        function v = from_unit(obj, u)
            %FROM_UNIT The value at position u in [0, 1] of the range.
            [a, b] = obj.span();
            x = a + u * (b - a);
            if obj.log
                x = exp(x);
            end
            if obj.kind == "int"
                v = min(max(floor(x), obj.low), obj.high);  % exp(log(low)) can fall just below low
            else
                v = min(max(str2double(sprintf("%.4g", x)), obj.low), obj.high);  % 4 significant digits read well in papers
            end
        end

        function u = to_unit(obj, value)
            %TO_UNIT The inverse of from_unit (an integer maps to the middle of its cell).
            [a, b] = obj.span();
            x = value;
            if obj.kind == "int"
                x = value + 0.5;
            end
            if obj.log
                x = log(x);
            end
            if b > a
                u = min(max((x - a) / (b - a), 0), 1);
            else
                u = 0.5;
            end
        end
    end

    methods (Access = private)
        function [a, b] = span(obj)
            top = obj.high;
            if obj.kind == "int"
                top = obj.high + 1;
            end
            if obj.log
                a = log(obj.low);
                b = log(top);
            else
                a = obj.low;
                b = top;
            end
        end
    end
end
