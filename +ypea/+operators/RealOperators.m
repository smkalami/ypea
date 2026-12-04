classdef RealOperators < ypea.operators.VariableOperators
    %REALOPERATORS Blend crossover (BLX alpha) and Gaussian mutation with a step of sigma * (ub - lb).
    %   ops = ypea.operators.RealOperators(var, alpha=0.1, rate=0.1, sigma=0.1)

    methods
        function obj = RealOperators(var, varargin)
            obj@ypea.operators.VariableOperators(var, varargin{:});
        end

        function [y1, y2] = crossover(obj, x1, x2, rng)
            n = size(x1, 1);
            a1 = reshape(x1, n, []);
            a2 = reshape(x2, n, []);
            lb = obj.var.lb;
            ub = obj.var.ub;
            a = rng.uniform(-obj.alpha, 1 + obj.alpha, size(a1));
            y1 = reshape(min(max(a .* a1 + (1 - a) .* a2, lb), ub), size(x1));
            y2 = reshape(min(max(a .* a2 + (1 - a) .* a1, lb), ub), size(x2));
        end

        function y = mutate(obj, x, rng)
            n = size(x, 1);
            flat = reshape(x, n, []);
            m = size(flat, 2);
            step = flags(rng, n, m, obj.rate) .* rng.standard_normal(n, m);
            lb = obj.var.lb;
            ub = obj.var.ub;
            y = reshape(min(max(flat + step * obj.sigma .* (ub - lb), lb), ub), size(x));
        end
    end
end
