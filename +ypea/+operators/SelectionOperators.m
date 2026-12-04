classdef SelectionOperators < ypea.operators.VariableOperators
    %SELECTIONOPERATORS Operators of an ordered selection of k distinct items.
    %   Crossover takes an item from the other parent at a random half of
    %   the positions, when the child does not hold it yet. Mutation replaces
    %   one item with an unused one, or swaps two positions.

    methods
        function obj = SelectionOperators(var, varargin)
            obj@ypea.operators.VariableOperators(var, varargin{:});
        end

        function [y1, y2] = crossover(obj, x1, x2, rng)
            k = obj.var.k;
            a = reshape(x1, [], k);
            b = reshape(x2, [], k);
            take = rng.random(size(a)) < 0.5;
            c1 = a;
            c2 = b;
            for r = 1:size(a, 1)
                for j = find(take(r, :))
                    if ~any(c1(r, :) == b(r, j))
                        c1(r, j) = b(r, j);
                    end
                    if ~any(c2(r, :) == a(r, j))
                        c2(r, j) = a(r, j);
                    end
                end
            end
            y1 = reshape(c1, size(x1));
            y2 = reshape(c2, size(x2));
        end

        function y = mutate(obj, x, rng)
            k = obj.var.k;
            n = obj.var.n;
            a = reshape(x, [], k);
            rows = size(a, 1);
            replace = (rng.random(rows, 1) < 0.5) | (k == 1);
            pos = rng.index(k, rows, 1);
            other = rng.index(max(n - k, 1), rows, 1);
            pos2 = mod(pos + rng.integers(0, max(k - 1, 1), rows, 1), k) + 1;
            out = a;
            for r = 1:rows
                if replace(r) && n > k
                    unused = setdiff(1:n, a(r, :));
                    out(r, pos(r)) = unused(other(r));
                elseif k > 1
                    out(r, pos(r)) = a(r, pos2(r));
                    out(r, pos2(r)) = a(r, pos(r));
                end
            end
            y = reshape(out, size(x));
        end
    end
end
