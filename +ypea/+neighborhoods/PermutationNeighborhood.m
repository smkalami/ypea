classdef PermutationNeighborhood < ypea.neighborhoods.Neighborhood
    %PERMUTATIONNEIGHBORHOOD Swap two positions, move one item to another position
    %   (insertion), or reverse the segment between two positions
    %   (inversion, 2-opt on a tour).
    %   A made move makes tabu an item going back to where it was. For
    %   inversion with inversion_attribute "edges" (default), it makes tabu
    %   a removed edge coming back.

    properties (Constant)
        all_kinds = ["swap", "insertion", "inversion"]
    end

    properties (SetAccess = protected)
        inversion_attribute = "edges"
    end

    methods
        function obj = PermutationNeighborhood(var, kinds, inversion_attribute)
            if nargin < 2
                kinds = [];
            end
            obj@ypea.neighborhoods.Neighborhood(var, kinds);
            if nargin < 3
                inversion_attribute = "edges";
            end
            n = var.n;
            obj.row_size = n;
            obj.row_attributes_size = 2 * n * n;
            if ~any(string(inversion_attribute) == ["edges", "positions"])
                error("ypea:moves", "inversion_attribute must be ""edges"" or ""positions"".");
            end
            obj.inversion_attribute = string(inversion_attribute);
        end

        function c = row_count(~, row, kind)
            n = numel(row);
            if n < 2
                c = 0;
            elseif kind == "insertion"
                c = (n - 1) ^ 2;
            else
                c = n * (n - 1) / 2;
            end
        end

        function M = row_moves(obj, row, kind)
            n = numel(row);
            if kind ~= "insertion"
                M = obj.pairs(n);
                return
            end
            [j, i] = find(~eye(n));
            keep = j ~= i - 1;  % moving item i - 1 to i is the same as moving item i to i - 1
            M = [i(keep), j(keep)];
        end

        function M = row_sample(obj, row, kind, size_, rng)
            n = numel(row);
            if kind ~= "insertion"
                M = obj.two(rng, n, size_);
                return
            end
            i = rng.integers(0, n, size_, 1);
            M = [i, mod(i + 1 + rng.integers(0, n - 1, size_, 1), n)] + 1;
        end

        function Y = row_apply(~, row, kind, M)
            i = M(:, 1);
            j = M(:, 2);
            p = 1:numel(row);
            if kind == "swap"
                src = p + (p == i) .* (j - p) + (p == j) .* (i - p);
            elseif kind == "inversion"
                inside = p >= i & p <= j;
                src = p + inside .* (i + j - 2 * p);
            else  % the item at i goes to position j
                fwd = p + (p >= i & p < j);
                back = p - (p > j & p <= i);
                src = (i < j) .* fwd + (i >= j) .* back;
                src(p == j) = 0;
                src = src + (p == j) .* i;
            end
            Y = reshape(row(src), size(src));
        end

        function [made, checked] = row_attributes(obj, row, kind, M)
            n = numel(row);
            i = M(:, 1);
            j = M(:, 2);
            a = reshape(row(i), [], 1) - 1;  % 0-based items and positions, as in Python
            b = reshape(row(j), [], 1) - 1;
            i0 = i - 1;
            j0 = j - 1;
            if kind == "insertion"
                % moving to the next position is also a swap with the neighbor, so both items count
                adj = abs(i - j) == 1;
                made = [a * n + i0, ypea.neighborhoods.PermutationNeighborhood.where(adj, b * n + j0)];
                checked = [a * n + j0, ypea.neighborhoods.PermutationNeighborhood.where(adj, b * n + i0)];
            elseif kind == "inversion" && obj.inversion_attribute == "edges"
                before = reshape(row(mod(i0 - 1, n) + 1), [], 1) - 1;
                after = reshape(row(mod(j0 + 1, n) + 1), [], 1) - 1;
                edge = @(u, v) n * n + min(u, v) * n + max(u, v);
                made = [edge(before, a), edge(b, after)];
                checked = [edge(before, b), edge(a, after)];
            else
                made = [a * n + i0, b * n + j0];
                checked = [a * n + j0, b * n + i0];
            end
        end

        function t = row_touched(~, ~, ~, M)
            t = M(:, 1:2) - 1;
        end
    end

    methods (Static, Access = private)
        function v = where(mask, values)
            v = -ones(size(values));
            v(mask) = values(mask);
        end
    end
end
