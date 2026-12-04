classdef Selection < ypea.RowVariable
    %SELECTION An ordered selection of k distinct items out of 1..n.
    %   ypea.Selection(name, n, k) gives a 1 x k row of item indices. With
    %   count=m, the value is an m x k matrix.
    %
    %   Example:
    %       team = ypea.Selection("team", 30, 5);

    properties (SetAccess = protected)
        n  % number of items
        k  % number of items selected
    end

    methods
        function obj = Selection(name, varargin)
            o = ypea.internal.parse_args(varargin, ["n", "k", "count"], ...
                struct("n", [], "k", [], "count", []), "ypea.Selection");
            ypea.internal.check_count(o.n, 1, "n", name);
            ypea.internal.check_count(o.k, 1, "k", name);
            if o.k > o.n
                error("ypea:variable", "%s: k must be between 1 and n.", string(name));
            end
            obj = obj.init_rows(name, double(o.n), o.count, [1, double(o.k)]);
            obj.n = double(o.n);
            obj.k = double(o.k);
        end
    end

    methods (Access = protected)
        function out = decode_rows(obj, R)
            [~, order] = sort(R, 2);
            out = order(:, 1:obj.k);
        end

        function R = encode_rows(obj, values)
            R = obj.ranks_to_codes(vertcat(values{:}), obj.n);
        end
    end
end
