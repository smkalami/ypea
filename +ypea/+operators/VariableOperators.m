classdef (Abstract) VariableOperators < handle
    %VARIABLEOPERATORS Base class of the native operators of one variable.
    %   A native operator works on the decoded values of one variable: a
    %   batch with one solution per row (the first dimension). crossover
    %   takes two batches and returns two, mutate takes one and returns one.
    %   sigma is updated by the algorithm when its step size decays.

    properties
        var          % the variable
        alpha = 0.1  % blend crossover inflation (Real)
        rate = 0.1   % fraction of elements changed by a mutation (Real, Integer)
        sigma = 0.1  % mutation step, a fraction of ub - lb (Real, Integer)
    end

    methods
        function obj = VariableOperators(var, varargin)
            o = ypea.internal.parse_args(varargin, string.empty, ...
                struct("alpha", 0.1, "rate", 0.1, "sigma", 0.1), class(obj));
            obj.var = var;
            obj.alpha = o.alpha;
            obj.rate = o.rate;
            obj.sigma = o.sigma;
        end
    end

    methods (Abstract)
        [y1, y2] = crossover(obj, x1, x2, rng)
        y = mutate(obj, x, rng)
    end
end
