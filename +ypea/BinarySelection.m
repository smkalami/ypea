classdef BinarySelection < ypea.RowVariable
    %BINARYSELECTION A 0/1 mask of length n with exactly k ones.
    %   ypea.BinarySelection(name, n, k) gives a 1 x n row. With count=m,
    %   the value is an m x n matrix.
    %
    %   Example:
    %       chosen = ypea.BinarySelection("chosen", 30, 5);

    properties (SetAccess = protected)
        n  % length of the mask
        k  % number of ones
    end

    methods
        function obj = BinarySelection(name, varargin)
            o = ypea.internal.parse_args(varargin, ["n", "k", "count"], ...
                struct("n", [], "k", [], "count", []), "ypea.BinarySelection");
            ypea.internal.check_count(o.n, 1, "n", name);
            ypea.internal.check_count(o.k, 1, "k", name);
            if o.k > o.n
                error("ypea:variable", "%s: k must be between 1 and n.", string(name));
            end
            obj = obj.init_rows(name, double(o.n), o.count, [1, double(o.n)]);
            obj.n = double(o.n);
            obj.k = double(o.k);
        end
    end

    methods (Access = protected)
        function out = decode_rows(obj, R)
            [~, order] = sort(R, 2);
            m = size(R, 1);
            out = zeros(m, obj.n);
            rows_ = repmat((1:m)', 1, obj.k);
            out(sub2ind(size(out), rows_, order(:, 1:obj.k))) = 1;
        end

        function R = encode_rows(obj, values)
            masks = vertcat(values{:});
            [~, order] = sort(-masks, 2);
            R = obj.ranks_to_codes(order(:, 1:obj.k), obj.n);
        end
    end
end
