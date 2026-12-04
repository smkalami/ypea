classdef BinarySelectionNeighborhood < ypea.neighborhoods.Neighborhood
    %BINARYSELECTIONNEIGHBORHOOD Swap a one and a zero.
    %   A made move makes tabu the removed item coming back.

    properties (Constant)
        all_kinds = "swap"
    end

    methods
        function obj = BinarySelectionNeighborhood(var, kinds)
            if nargin < 2
                kinds = [];
            end
            obj@ypea.neighborhoods.Neighborhood(var, kinds);
            obj.row_size = var.n;
            obj.row_attributes_size = var.n;
        end

        function c = row_count(obj, ~, ~)
            c = obj.var.k * (obj.var.n - obj.var.k);
        end

        function M = row_moves(~, row, ~)
            ones_ = reshape(find(row), [], 1);
            zeros_ = reshape(find(row == 0), [], 1);
            M = [reshape(repelem(ones_, numel(zeros_)), [], 1), repmat(zeros_, numel(ones_), 1)];
        end

        function M = row_sample(~, row, ~, size_, rng)
            ones_ = reshape(find(row), [], 1);
            zeros_ = reshape(find(row == 0), [], 1);
            M = [ones_(rng.index(numel(ones_), size_, 1)), zeros_(rng.index(numel(zeros_), size_, 1))];
        end

        function Y = row_apply(~, row, ~, M)
            n = size(M, 1);
            Y = repmat(row, n, 1);
            Y(sub2ind(size(Y), (1:n)', M(:, 1))) = 0;
            Y(sub2ind(size(Y), (1:n)', M(:, 2))) = 1;
        end

        function [made, checked] = row_attributes(~, ~, ~, M)
            made = M(:, 1) - 1;
            checked = M(:, 2) - 1;
        end

        function t = row_touched(~, ~, ~, M)
            t = M(:, 1:2) - 1;
        end
    end
end
