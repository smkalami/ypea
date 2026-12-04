classdef Real < ypea.Variable
    %REAL Continuous values in [lb, ub].
    %   ypea.Real(name, shape=d, lb=..., ub=...). The bounds may be arrays,
    %   and the shape follows them when it is not given. A shape d gives a
    %   row vector, [r c] a matrix.
    %
    %   Example:
    %       x = ypea.Real("x", shape=20, lb=-10, ub=10);

    properties (SetAccess = protected)
        lb  % lower bounds, a row in MATLAB's column order
        ub  % upper bounds, a row in MATLAB's column order
    end

    methods
        function obj = Real(name, varargin)
            defaults = struct("shape", [], "lb", 0, "ub", 1);
            o = ypea.internal.parse_args(varargin, ["shape", "lb", "ub"], defaults, "ypea.Real");
            obj = obj.init_name(name);
            obj.shape = ypea.internal.value_shape(o.shape, o.lb, o.ub, obj.name);
            obj.lb = ypea.internal.expand_bound(o.lb, obj.shape, obj.name);
            obj.ub = ypea.internal.expand_bound(o.ub, obj.shape, obj.name);
            if any(obj.ub < obj.lb)
                error("ypea:variable", "%s: upper bound is below lower bound.", obj.name);
            end
            obj.code_size = prod(obj.shape);
        end

        function values = decode(obj, codes)
            values = obj.to_batch(obj.lb + (obj.ub - obj.lb) .* codes);
        end

        function codes = encode(obj, value)
            v = double(value(:)');
            span = obj.ub - obj.lb;
            span(span <= 0) = 1;
            codes = min(max((v - obj.lb) ./ span, 0), 1);
        end
    end
end
