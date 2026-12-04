classdef Permutation < ypea.RowVariable
    %PERMUTATION A permutation of 1..n.
    %   ypea.Permutation(name, n) gives a 1 x n row. With count=m, the value
    %   is an m x n matrix with one permutation per row.
    %
    %   Example:
    %       tour = ypea.Permutation("tour", 20);

    properties (SetAccess = protected)
        n  % number of items
    end

    methods
        function obj = Permutation(name, varargin)
            o = ypea.internal.parse_args(varargin, ["n", "count"], struct("n", [], "count", []), ...
                "ypea.Permutation");
            ypea.internal.check_count(o.n, 1, "n", name);
            obj = obj.init_rows(name, double(o.n), o.count, [1, double(o.n)]);
            obj.n = double(o.n);
        end
    end

    methods (Access = protected)
        function out = decode_rows(~, R)
            [~, out] = sort(R, 2);
        end

        function R = encode_rows(obj, values)
            R = obj.ranks_to_codes(vertcat(values{:}), obj.n);
        end
    end
end
