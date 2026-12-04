classdef Partition < ypea.RowVariable
    %PARTITION Split items 1..n into k groups (some may be empty).
    %   ypea.Partition(name, n, k) gives a 1 x k cell array of index row
    %   vectors. With count=m, the value is an m x k cell array.
    %
    %   The code has n + k - 1 keys: n items and k - 1 separators, sorted
    %   together. Partition values are cell arrays, so problems with a
    %   Partition cannot be vectorized.
    %
    %   Example:
    %       groups = ypea.Partition("groups", 12, 3);

    properties (SetAccess = protected)
        n  % number of items
        k  % number of groups
    end

    methods
        function obj = Partition(name, varargin)
            o = ypea.internal.parse_args(varargin, ["n", "k", "count"], ...
                struct("n", [], "k", [], "count", []), "ypea.Partition");
            ypea.internal.check_count(o.n, 1, "n", name);
            ypea.internal.check_count(o.k, 1, "k", name);
            obj = obj.init_rows(name, double(o.n + o.k - 1), o.count, [1, double(o.k)]);
            obj.n = double(o.n);
            obj.k = double(o.k);
            obj.array_valued = false;
        end
    end

    methods (Access = protected)
        function out = decode_rows(obj, R)
            [~, order] = sort(R, 2);
            m = size(R, 1);
            out = cell(m, 1);
            for r = 1:m
                out{r} = obj.groups_of(order(r, :));
            end
        end

        function R = encode_rows(obj, values)
            orders = zeros(numel(values), obj.row_code_size);
            for r = 1:numel(values)
                groups = values{r};
                seq = [];
                for j = 1:obj.k
                    if j > 1
                        seq(end + 1) = obj.n + j - 1; %#ok<AGROW>  separator
                    end
                    seq = [seq, double(groups{j}(:)')]; %#ok<AGROW>
                end
                orders(r, :) = seq;
            end
            R = obj.ranks_to_codes(orders, obj.row_code_size);
        end
    end

    methods (Access = protected)
        function groups = groups_of(obj, row)
            % the groups of one sorted row: items between the separators (indices above n)
            cuts = find(row > obj.n);
            groups = cell(1, obj.k);
            start = 1;
            for j = 1:numel(cuts)
                groups{j} = row(start:cuts(j) - 1);
                start = cuts(j) + 1;
            end
            groups{obj.k} = row(start:end);
        end
    end
end
