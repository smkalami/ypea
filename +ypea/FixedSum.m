classdef FixedSum < ypea.Variable
    %FIXEDSUM Nonnegative reals with a fixed sum.
    %   ypea.FixedSum(name, shape, target=1, dim=[]). With dim empty, all
    %   elements sum to target. With dim=1, each column sums to its target
    %   (one value, or one per column). With dim=2, each row sums to its
    %   target (one value, or one per row), as in sum(x, dim).
    %
    %   Example:
    %       w = ypea.FixedSum("w", 5);                         % 5 weights that sum to 1
    %       a = ypea.FixedSum("a", [3 4], target=10, dim=2);   % each row sums to 10

    properties (SetAccess = protected)
        target  % the sum, or one sum per column (dim=1) or per row (dim=2)
        dim     % [] for all elements, 1 for columns, 2 for rows
    end

    methods
        function obj = FixedSum(name, varargin)
            o = ypea.internal.parse_args(varargin, ["shape", "target", "dim"], ...
                struct("shape", [], "target", 1, "dim", []), "ypea.FixedSum");
            obj = obj.init_name(name);
            if isempty(o.shape)
                error("ypea:variable", "%s: FixedSum needs a shape.", obj.name);
            end
            obj.shape = ypea.internal.value_shape(o.shape, 0, 0, obj.name);
            t = double(o.target);
            if isempty(o.dim)
                if ~isscalar(t)
                    error("ypea:variable", "%s: target must be a number when dim is empty.", obj.name);
                end
            elseif isequal(o.dim, 1) || isequal(o.dim, 2)
                m = obj.shape(3 - o.dim);  % columns for dim=1, rows for dim=2
                if isscalar(t)
                    t = repmat(t, 1, m);
                elseif numel(t) == m
                    t = t(:)';
                else
                    error("ypea:variable", "%s: target needs 1 or %d values.", obj.name, m);
                end
            else
                error("ypea:variable", "%s: dim must be empty, 1 or 2.", obj.name);
            end
            obj.target = t;
            obj.dim = o.dim;
            obj.code_size = prod(obj.shape);
        end

        function values = decode(obj, codes)
            n = size(codes, 1);
            c = reshape(codes, [n, obj.shape]);
            s = obj.sums(c);
            % all zero codes would give 0/0: share the target equally instead
            zero = s <= 0;
            c(repmat(zero, obj.repeats())) = 1;
            s = obj.sums(c);
            values = obj.to_batch(reshape(obj.target_array() .* c ./ s, n, []));
        end

        function codes = encode(obj, value)
            v = abs(double(reshape(value, [1, obj.shape])));
            if isempty(obj.dim)
                m = max(v(:));
            else
                m = max(v, [], obj.dim + 1);
            end
            m(m <= 0) = 1;
            codes = reshape(v ./ m, 1, []);
        end
    end

    methods (Access = private)
        function s = sums(obj, c)
            % sums over the fixed groups of each solution, keeping dimensions for expansion
            if isempty(obj.dim)
                s = sum(sum(c, 2), 3);
            else
                s = sum(c, obj.dim + 1);
            end
        end

        function r = repeats(obj)
            if isempty(obj.dim)
                r = [1, obj.shape];
            elseif obj.dim == 1
                r = [1, obj.shape(1), 1];
            else
                r = [1, 1, obj.shape(2)];
            end
        end

        function t = target_array(obj)
            if isempty(obj.dim)
                t = obj.target;
            elseif obj.dim == 1
                t = reshape(obj.target, 1, 1, []);
            else
                t = reshape(obj.target, 1, []);
            end
        end
    end
end
