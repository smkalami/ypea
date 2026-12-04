classdef BinarySelectionOperators < ypea.operators.VariableOperators
    %BINARYSELECTIONOPERATORS Operators of a 0/1 mask with exactly k ones.
    %   Crossover keeps the common ones and shares the others at random
    %   between the two children. Mutation swaps a one and a zero.

    methods
        function obj = BinarySelectionOperators(var, varargin)
            obj@ypea.operators.VariableOperators(var, varargin{:});
        end

        function [y1, y2] = crossover(obj, x1, x2, rng)
            n = obj.var.n;
            a = reshape(x1, [], n) ~= 0;
            b = reshape(x2, [], n) ~= 0;
            c1 = double(a & b);
            c2 = c1;
            for r = 1:size(a, 1)
                diff = find(xor(a(r, :), b(r, :)));
                diff = diff(rng.permutation(numel(diff)));
                half = floor(numel(diff) / 2);
                c1(r, diff(1:half)) = 1;
                c2(r, diff(half + 1:end)) = 1;
            end
            y1 = reshape(c1, size(x1));
            y2 = reshape(c2, size(x2));
        end

        function y = mutate(obj, x, rng)
            n = obj.var.n;
            k = obj.var.k;
            a = reshape(x, [], n) ~= 0;
            rows = size(a, 1);
            if k == n
                y = x;
                return
            end
            one = rng.index(k, rows, 1);
            zero = rng.index(n - k, rows, 1);
            out = double(a);
            for r = 1:rows
                ones_ = find(a(r, :));
                zeros_ = find(~a(r, :));
                out(r, ones_(one(r))) = 0;
                out(r, zeros_(zero(r))) = 1;
            end
            y = reshape(out, size(x));
        end
    end
end
