classdef Binary < ypea.Integer
    %BINARY Values 0 or 1.
    %   ypea.Binary(name, shape=d).
    %
    %   Example:
    %       x = ypea.Binary("x", shape=20);

    methods
        function obj = Binary(name, varargin)
            o = ypea.internal.parse_args(varargin, "shape", struct("shape", []), "ypea.Binary");
            obj@ypea.Integer(name, "shape", o.shape, "lb", 0, "ub", 1);
        end
    end
end
