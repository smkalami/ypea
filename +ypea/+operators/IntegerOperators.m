classdef IntegerOperators < ypea.operators.VariableOperators
    %INTEGEROPERATORS Uniform crossover, and a mutation that creeps or resets.
    %   ops = ypea.operators.IntegerOperators(var, alpha=0.1, rate=0.1, sigma=0.1, creep=0.5)
    %   A changed element creeps (with probability creep) by up to
    %   sigma * (ub - lb) steps, at least one, or is reset to a different
    %   value. For Binary the reset is a bit flip.

    properties
        creep = 0.5  % probability that a changed element creeps instead of being reset
    end

    methods
        function obj = IntegerOperators(var, varargin)
            [varargin, extra] = ypea.operators.PermutationOperators.take(varargin, "creep");
            creep = 0.5;
            if isfield(extra, "creep")
                creep = extra.creep;
            end
            obj@ypea.operators.VariableOperators(var, varargin{:});
            if isa(var, "ypea.Binary")
                obj.creep = 0;
            else
                obj.creep = creep;
            end
        end

        function [y1, y2] = crossover(~, x1, x2, rng)
            [y1, y2] = ypea.operators.uniform_crossover(x1, x2, rng);
        end

        function y = mutate(obj, x, rng)
            n = size(x, 1);
            flat = reshape(x, n, []);
            m = size(flat, 2);
            lb = obj.var.lb;
            ub = obj.var.ub;
            width = ub - lb + 1;
            flag = flags(rng, n, m, obj.rate);
            reset = lb + mod(flat - lb + 1 + rng.integers(0, max(width - 1, 1), n, m), width);
            if obj.creep
                s = max(ypea.internal.round_even(obj.sigma * (width - 1)), 1);
                step = 1 + rng.integers(0, s, n, m);
                down = rng.random(n, m) < 0.5;
                step(down) = -step(down);
                creep_ = min(max(flat + step, lb), ub);
                use = rng.random(n, m) < obj.creep;
                reset(use) = creep_(use);
            end
            out = flat;
            out(flag) = reset(flag);
            y = reshape(out, size(x));
        end
    end
end
