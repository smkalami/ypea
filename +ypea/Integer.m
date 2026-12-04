classdef Integer < ypea.Variable
    %INTEGER Integer values in [lb, ub], both included.
    %   ypea.Integer(name, shape=d, lb=..., ub=...). The bounds may be
    %   arrays, and the shape follows them when it is not given.
    %
    %   Example:
    %       k = ypea.Integer("k", shape=5, lb=0, ub=9);

    properties (SetAccess = protected)
        lb  % lower bounds, a row in MATLAB's column order
        ub  % upper bounds, a row in MATLAB's column order
    end

    methods
        function obj = Integer(name, varargin)
            defaults = struct("shape", [], "lb", 0, "ub", 1);
            o = ypea.internal.parse_args(varargin, ["shape", "lb", "ub"], defaults, "ypea.Integer");
            obj = obj.init_name(name);
            obj.shape = ypea.internal.value_shape(o.shape, o.lb, o.ub, obj.name);
            obj.lb = ceil(ypea.internal.expand_bound(o.lb, obj.shape, obj.name));
            obj.ub = floor(ypea.internal.expand_bound(o.ub, obj.shape, obj.name));
            if any(obj.ub < obj.lb)
                error("ypea:variable", "%s: upper bound is below lower bound.", obj.name);
            end
            obj.code_size = prod(obj.shape);
        end

        function values = decode(obj, codes)
            width = obj.ub - obj.lb + 1;
            % min() keeps code 1 at ub instead of ub + 1
            values = obj.to_batch(obj.lb + min(floor(width .* codes), width - 1));
        end

        function codes = encode(obj, value)
            v = double(value(:)');
            codes = (v - obj.lb + 0.5) ./ (obj.ub - obj.lb + 1);
        end
    end
end
