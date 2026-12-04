classdef PartitionNeighborhood < ypea.neighborhoods.Neighborhood
    %PARTITIONNEIGHBORHOOD Move an item to another group, or swap two items of
    %   different groups. Items keep their order inside each group, and a
    %   moved item goes to the end of its new group.
    %   A made move makes tabu the item going back.

    properties (Constant)
        all_kinds = ["move", "swap"]
    end

    properties (SetAccess = protected, Hidden)
        matrix  % true for BinaryPartition (values are k x n 0/1 matrices)
    end

    methods
        function obj = PartitionNeighborhood(var, kinds)
            if nargin < 2
                kinds = [];
            end
            obj@ypea.neighborhoods.Neighborhood(var, kinds);
            obj.row_size = var.n;
            obj.row_attributes_size = var.n * var.k;
            obj.matrix = isa(var, "ypea.BinaryPartition");
        end

        function lab = labels(obj, row)
            % the group (1-based) of each item, a row
            if obj.matrix
                [~, lab] = max(row, [], 1);
                return
            end
            lab = zeros(1, obj.var.n);
            for g = 1:numel(row)
                lab(row{g}) = g;
            end
        end

        function c = row_count(obj, row, kind)
            n = obj.var.n;
            k = obj.var.k;
            if kind == "move"
                c = n * (k - 1);
                return
            end
            sizes = accumarray(obj.labels(row)', 1, [k, 1]);
            c = (n * n - sum(sizes .^ 2, 1)) / 2;
        end

        function M = row_moves(obj, row, kind)
            lab = obj.labels(row);
            n = obj.var.n;
            k = obj.var.k;
            if kind == "swap"
                P = obj.pairs(n);
                M = P(lab(P(:, 1)) ~= lab(P(:, 2)), :);
                return
            end
            i = reshape(repelem((1:n)', k - 1), [], 1);
            g = mod(reshape(lab(i), [], 1) + repmat((0:k - 2)', n, 1), k) + 1;
            M = [i, g];
        end

        function M = row_sample(obj, row, kind, size_, rng)
            lab = obj.labels(row);
            n = obj.var.n;
            k = obj.var.k;
            if kind == "move"
                i = rng.index(n, size_, 1);
                g = mod(reshape(lab(i), [], 1) + rng.integers(0, k - 1, size_, 1), k) + 1;
                M = [i, g];
                return
            end
            sizes = accumarray(lab', 1, [k, 1])';
            % pick i among the items that have a partner, weighted by their number of partners
            partners = n - sizes(lab);
            cdf = cumsum(partners, 2);
            u = rng.random(size_, 1) * cdf(end);
            i = min(sum(cdf <= u, 2), n - 1) + 1;
            [~, order] = sort(lab, 2);  % stable
            start = [0, cumsum(sizes, 2)];
            % j is drawn among the items of the other groups: skip over the group of i
            gi = reshape(lab(i), [], 1);
            v = rng.integers(0, reshape(partners(i), [], 1), size_, 1);
            s0 = reshape(start(gi), [], 1);
            v = v + (v >= s0) .* reshape(sizes(gi), [], 1);
            j = reshape(order(v + 1), [], 1);
            M = [min(i, j), max(i, j)];
        end

        function Y = row_apply(obj, row, kind, M)
            lab = obj.labels(row);
            base = obj.groups(row);
            Y = cell(size(M, 1), 1);
            for t = 1:size(M, 1)
                a = M(t, 1);
                b = M(t, 2);
                g = base;
                if kind == "move"
                    g{lab(a)} = g{lab(a)}(g{lab(a)} ~= a);
                    g{b} = [g{b}, a];
                else
                    ga = lab(a);
                    gb = lab(b);
                    g{ga}(g{ga} == a) = b;
                    g{gb}(g{gb} == b) = a;
                end
                Y{t} = obj.value(g);
            end
        end

        function [made, checked] = row_attributes(obj, row, kind, M)
            lab = obj.labels(row) - 1;
            k = obj.var.k;
            a = M(:, 1);
            b = M(:, 2);
            la = reshape(lab(a), [], 1);
            if kind == "move"
                made = (a - 1) * k + la;
                checked = (a - 1) * k + b - 1;
                return
            end
            lb_ = reshape(lab(b), [], 1);
            made = [(a - 1) * k + la, (b - 1) * k + lb_];
            checked = [(a - 1) * k + lb_, (b - 1) * k + la];
        end

        function t = row_touched(~, ~, kind, M)
            if kind == "move"
                t = M(:, 1) - 1;
            else
                t = M(:, 1:2) - 1;
            end
        end
    end

    methods (Access = private)
        function g = groups(obj, row)
            % the items of each group, a 1 x k cell of rows
            if obj.matrix
                g = cell(1, obj.var.k);
                for j = 1:obj.var.k
                    g{j} = find(row(j, :));
                end
            else
                g = cellfun(@(x) reshape(double(x), 1, []), row, "UniformOutput", false);
            end
        end

        function v = value(obj, g)
            if obj.matrix
                v = zeros(obj.var.k, obj.var.n);
                for j = 1:obj.var.k
                    v(j, g{j}) = 1;
                end
            else
                v = g;
            end
        end
    end
end
