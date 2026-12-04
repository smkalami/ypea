classdef FixedSumNeighborhood < ypea.neighborhoods.Neighborhood
    %FIXEDSUMNEIGHBORHOOD Move a random part of one element to another element with
    %   the same fixed sum (transfer).
    %   A made move makes tabu the reverse transfer.

    properties (Constant)
        all_kinds = "transfer"
    end

    properties (SetAccess = protected, Hidden)
        group  % 0-based group of each element (in MATLAB's column order): all, per column or per row
        order  % elements sorted by group (stable)
        where  % 0-based position of each element in order
        sizes  % elements per group, a row
    end

    methods
        function obj = FixedSumNeighborhood(var, kinds)
            if nargin < 2
                kinds = [];
            end
            obj@ypea.neighborhoods.Neighborhood(var, kinds);
            size_ = var.code_size;
            obj.row_size = size_;
            obj.row_attributes_size = size_ * size_;
            r = var.shape(1);
            p = 0:size_ - 1;
            if isempty(var.dim)
                obj.group = zeros(1, size_);
            elseif var.dim == 1
                obj.group = floor(p / r);  % each column sums to its target
            else
                obj.group = mod(p, r);     % each row sums to its target
            end
            [~, obj.order] = sort(obj.group, 2);
            obj.where = zeros(1, size_);
            obj.where(obj.order) = 0:size_ - 1;
            obj.sizes = accumarray(obj.group' + 1, 1)';
        end

        function R = row_codes(obj, Y)
            R = zeros(size(Y));
            for t = 1:size(Y, 1)
                R(t, :) = obj.var.encode(Y(t, :));
            end
        end

        function c = row_count(obj, row, ~)
            if any(obj.sizes(obj.group + 1) > 1 & row > 0)
                c = Inf;
            else
                c = 0;
            end
        end

        function n = sample_count(obj, ~, ~)
            n = sum(obj.sizes .* (obj.sizes - 1), 2);  % one per ordered pair of elements with the same sum
        end

        function M = row_moves(~, ~, ~) %#ok<STOUT>
            error("ypea:moves", "transfer moves cannot be listed, only sampled.");
        end

        function M = row_sample(obj, row, ~, size_, rng)
            src = find(obj.sizes(obj.group + 1) > 1 & row > 0);
            a = reshape(src(rng.index(numel(src), size_, 1)), [], 1);
            ga = reshape(obj.group(a), [], 1) + 1;
            start = [0, cumsum(obj.sizes, 2)];
            u = reshape(start(ga), [], 1) + rng.integers(0, reshape(obj.sizes(ga), [], 1) - 1, size_, 1);
            u = u + (u >= reshape(obj.where(a), [], 1));
            b = reshape(obj.order(u + 1), [], 1);  % another element of the same group
            M = [a, b, rng.random(size_, 1)];
        end

        function Y = row_apply(~, row, ~, M)
            n = size(M, 1);
            a = M(:, 1);
            b = M(:, 2);
            Y = repmat(row, n, 1);
            amount = M(:, 3) .* reshape(row(a), [], 1);
            ia = sub2ind(size(Y), (1:n)', a);
            ib = sub2ind(size(Y), (1:n)', b);
            Y(ia) = Y(ia) - amount;
            Y(ib) = Y(ib) + amount;
        end

        function [made, checked] = row_attributes(obj, ~, ~, M)
            n = obj.row_size;
            a = M(:, 1) - 1;
            b = M(:, 2) - 1;
            made = b * n + a;
            checked = a * n + b;
        end

        function t = row_touched(~, ~, ~, M)
            t = M(:, 1:2) - 1;
        end
    end
end
