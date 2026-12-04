classdef (Abstract) Mutation < ypea.operators.Operator
    %MUTATION Base class of mutation operators: y = op.apply(x, rng).
    methods (Abstract)
        y = apply(obj, x, rng)
    end
end
