classdef IntegerNeighborhood < ypea.neighborhoods.Neighborhood
    %INTEGERNEIGHBORHOOD Change one component by plus or minus 1 (step), or set it to
    %   another value (reset). Binary variables have one kind, flip.
    %   A made move makes tabu the component going back to its old value.

    properties (Constant)
        all_kinds = ["step", "reset"]
    end

    properties (SetAccess = protected, Hidden)
        lb
        ub
        width
    end

    methods
        function obj = IntegerNeighborhood(var, kinds)
            if nargin < 2
                kinds = [];
            end
            if isa(var, "ypea.Binary") && (isempty(kinds) || isequal(string(kinds), "flip"))
                kinds = "reset";
            end
            obj@ypea.neighborhoods.Neighborhood(var, kinds);
            obj.lb = reshape(var.lb, 1, []);
            obj.ub = reshape(var.ub, 1, []);
            obj.width = obj.ub - obj.lb + 1;
            obj.row_size = numel(obj.lb);
            obj.row_attributes_size = obj.row_size * max(obj.width, [], 2);
        end

        function R = row_codes(obj, Y)
            R = (Y - obj.lb + 0.5) ./ obj.width;
        end

        function c = row_count(obj, row, kind)
            if kind == "reset"
                c = sum(obj.width - 1, 2);
            else
                c = sum(row > obj.lb, 2) + sum(row < obj.ub, 2);
            end
        end

        function M = row_moves(obj, row, kind)
            if kind == "reset"
                w = obj.width;
                % reshape: repelem of a single component gives a row
                c = reshape(repelem((1:numel(w))', w - 1), [], 1);
                start = reshape(repelem(reshape(cumsum(w - 1) - (w - 1), [], 1), w - 1), [], 1);
                k = (0:numel(c) - 1)' - start;  % 0 .. width - 2 inside each component
                lo = reshape(obj.lb(c), [], 1);
                v = lo + mod(reshape(row(c), [], 1) - lo + 1 + k, reshape(w(c), [], 1));
                M = [c, v];
                return
            end
            down = find(row > obj.lb);
            up = find(row < obj.ub);
            c = [down, up]';
            s = [-ones(numel(down), 1); ones(numel(up), 1)];
            M = [c, reshape(row(c), [], 1) + s];
        end

        function M = row_sample(obj, row, kind, size_, rng)
            free = find(obj.width > 1);
            c = reshape(free(rng.index(numel(free), size_, 1)), [], 1);
            x = reshape(row(c), [], 1);
            lo = reshape(obj.lb(c), [], 1);
            hi = reshape(obj.ub(c), [], 1);
            w = reshape(obj.width(c), [], 1);
            if kind == "reset"
                v = lo + mod(x - lo + 1 + rng.integers(0, w - 1, size_, 1), w);
            else
                s = 2 * (rng.random(size_, 1) >= 0.5) - 1;  % -1 when the draw is below 0.5
                s(x + s > hi) = -1;
                s(x + s < lo) = 1;
                v = x + s;
            end
            M = [c, v];
        end

        function Y = row_apply(~, row, ~, M)
            n = size(M, 1);
            Y = repmat(row, n, 1);
            Y(sub2ind(size(Y), (1:n)', M(:, 1))) = M(:, 2);
        end

        function [made, checked] = row_attributes(obj, row, ~, M)
            c = M(:, 1);
            w = max(obj.width, [], 2);
            lo = reshape(obj.lb(c), [], 1);
            made = (c - 1) * w + reshape(row(c), [], 1) - lo;
            checked = (c - 1) * w + M(:, 2) - lo;
        end

        function t = row_touched(~, ~, ~, M)
            t = M(:, 1) - 1;
        end
    end
end
