classdef (Abstract) Crossover < ypea.operators.Operator
    %CROSSOVER Base class of crossover operators: [y1, y2] = op.apply(x1, x2, rng).
    methods (Abstract)
        [y1, y2] = apply(obj, x1, x2, rng)
    end
end
