classdef SelectionNeighborhood < ypea.neighborhoods.Neighborhood
    %SELECTIONNEIGHBORHOOD Replace a selected item with an unused one, or swap two positions.
    %   A made move makes tabu the removed item coming back.

    properties (Constant)
        all_kinds = ["replace", "swap"]
    end

    methods
        function obj = SelectionNeighborhood(var, kinds)
            if nargin < 2
                kinds = [];
            end
            obj@ypea.neighborhoods.Neighborhood(var, kinds);
            obj.row_size = var.k;
            obj.row_attributes_size = var.n + var.n * var.k;
        end

        function c = row_count(obj, ~, kind)
            n = obj.var.n;
            k = obj.var.k;
            if kind == "replace"
                c = k * (n - k);
            else
                c = k * (k - 1) / 2;
            end
        end

        function M = row_moves(obj, row, kind)
            k = numel(row);
            if kind == "swap"
                M = obj.pairs(k);
                return
            end
            unused = reshape(setdiff(1:obj.var.n, row), [], 1);
            M = [reshape(repelem((1:k)', numel(unused)), [], 1), repmat(unused, k, 1)];
        end

        function M = row_sample(obj, row, kind, size_, rng)
            k = numel(row);
            if kind == "swap"
                M = obj.two(rng, k, size_);
                return
            end
            unused = reshape(setdiff(1:obj.var.n, row), [], 1);
            p = rng.index(k, size_, 1);
            M = [p, unused(rng.index(numel(unused), size_, 1))];
        end

        function Y = row_apply(~, row, kind, M)
            n = size(M, 1);
            a = M(:, 1);
            b = M(:, 2);
            Y = repmat(row, n, 1);
            ia = sub2ind(size(Y), (1:n)', a);
            if kind == "swap"
                ib = sub2ind(size(Y), (1:n)', b);
                Y(ia) = row(b);
                Y(ib) = row(a);
            else
                Y(ia) = b;
            end
        end

        function [made, checked] = row_attributes(obj, row, kind, M)
            a = M(:, 1);
            b = M(:, 2);
            if kind == "replace"
                made = reshape(row(a), [], 1) - 1;
                checked = b - 1;
                return
            end
            n = obj.var.n;
            k = obj.var.k;
            x = reshape(row(a), [], 1) - 1;
            y = reshape(row(b), [], 1) - 1;
            made = [n + x * k + a - 1, n + y * k + b - 1];
            checked = [n + x * k + b - 1, n + y * k + a - 1];
        end

        function t = row_touched(~, ~, kind, M)
            if kind == "replace"
                t = M(:, 1) - 1;
            else
                t = M(:, 1:2) - 1;
            end
        end
    end
end
