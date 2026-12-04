classdef RealNeighborhood < ypea.neighborhoods.Neighborhood
    %REALNEIGHBORHOOD Move one component by plus or minus step times its range
    %   (coordinate), or add Gaussian noise with standard deviation step times
    %   the range to every component (gaussian).
    %   A made coordinate move makes tabu the component moving back.

    properties (Constant)
        all_kinds = ["coordinate", "gaussian"]
    end

    properties
        step = 0.1  % fraction of each range
    end

    properties (SetAccess = protected, Hidden)
        lb
        ub
    end

    methods
        function obj = RealNeighborhood(var, kinds, step)
            if nargin < 2
                kinds = [];
            end
            obj@ypea.neighborhoods.Neighborhood(var, kinds);
            if nargin >= 3
                obj.step = step;
            end
            obj.lb = reshape(var.lb, 1, []);
            obj.ub = reshape(var.ub, 1, []);
            obj.row_size = numel(obj.lb);
            obj.row_attributes_size = 2 * obj.row_size;
        end

        function R = row_codes(obj, Y)
            span = obj.ub - obj.lb;
            span(span <= 0) = 1;
            R = min(max((Y - obj.lb) ./ span, 0), 1);
        end

        function c = row_count(obj, row, kind)
            if kind == "gaussian"
                c = Inf;
            else
                c = sum(row > obj.lb & obj.step > 0, 2) + sum(row < obj.ub & obj.step > 0, 2);
            end
        end

        function M = row_moves(obj, row, ~)
            down = find(row > obj.lb);
            up = find(row < obj.ub);
            M = [[down, up]', [-ones(numel(down), 1); ones(numel(up), 1)]];
        end

        function n = sample_count(obj, ~, ~)
            n = 2 * obj.row_size;  % as many as the coordinate moves
        end

        function M = row_sample(obj, row, kind, size_, rng)
            if kind == "gaussian"
                M = rng.standard_normal(size_, numel(row));
                return
            end
            c = rng.index(numel(row), size_, 1);
            s = 2 * (rng.random(size_, 1) >= 0.5) - 1;
            x = reshape(row(c), [], 1);
            s(x >= reshape(obj.ub(c), [], 1)) = -1;
            s(x <= reshape(obj.lb(c), [], 1) & x < reshape(obj.ub(c), [], 1)) = 1;
            M = [c, s];
        end

        function Y = row_apply(obj, row, kind, M)
            span = obj.ub - obj.lb;
            if kind == "gaussian"
                Y = min(max(row + obj.step * span .* M, obj.lb), obj.ub);
                return
            end
            n = size(M, 1);
            c = M(:, 1);
            Y = repmat(row, n, 1);
            lo = reshape(obj.lb(c), [], 1);
            hi = reshape(obj.ub(c), [], 1);
            Y(sub2ind(size(Y), (1:n)', c)) = min(max(reshape(row(c), [], 1) + M(:, 2) * obj.step .* ...
                reshape(span(c), [], 1), lo), hi);
        end

        function [made, checked] = row_attributes(~, ~, kind, M)
            if kind == "gaussian"
                made = -ones(size(M, 1), 1);
                checked = made;
                return
            end
            c = M(:, 1) - 1;
            up = M(:, 2) > 0;
            made = 2 * c + ~up;
            checked = 2 * c + up;
        end

        function t = row_touched(~, ~, kind, M)
            if kind == "gaussian"
                t = [];
            else
                t = M(:, 1) - 1;
            end
        end
    end
end
