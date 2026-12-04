classdef BinaryPartition < ypea.Partition
    %BINARYPARTITION Like Partition, but decodes to a k x n 0/1 assignment matrix.
    %   ypea.BinaryPartition(name, n, k) gives a k x n matrix whose entry
    %   (j, i) is 1 when item i is in group j. With count=m, the value is a
    %   k x n x m array, one assignment matrix per page.
    %
    %   Example:
    %       assign = ypea.BinaryPartition("assign", 12, 3);

    methods
        function obj = BinaryPartition(name, varargin)
            o = ypea.internal.parse_args(varargin, ["n", "k", "count"], ...
                struct("n", [], "k", [], "count", []), "ypea.BinaryPartition");
            obj@ypea.Partition(name, o.n, o.k, "count", o.count);
            obj.array_valued = true;
            obj = obj.init_rows(name, obj.row_code_size, o.count, [obj.k, obj.n]);
        end
    end

    methods (Access = protected)
        function out = decode_rows(obj, R)
            groups = decode_rows@ypea.Partition(obj, R);
            m = size(R, 1);
            out = zeros(m, obj.k * obj.n);
            for r = 1:m
                M = zeros(obj.k, obj.n);
                for j = 1:obj.k
                    M(j, groups{r}{j}) = 1;
                end
                out(r, :) = M(:)';
            end
        end

        function R = encode_rows(obj, values)
            parts = cell(size(values));
            for r = 1:numel(values)
                M = values{r};
                groups = cell(1, obj.k);
                for j = 1:obj.k
                    groups{j} = find(M(j, :));
                end
                parts{r} = groups;
            end
            R = encode_rows@ypea.Partition(obj, parts);
        end
    end
end
