classdef PermutationOperators < ypea.operators.VariableOperators
    %PERMUTATIONOPERATORS For each pair one crossover, and for each row one move, picked at random.
    %   ops = ypea.operators.PermutationOperators(var, crossovers=..., mutations=...)
    %   crossovers is a cell array of row crossovers f(p1, p2, i, j), by
    %   default {@order_crossover, @pmx, @cycle_crossover}. mutations is a
    %   cell array of row moves f(x, i, j, rng), by default {@swap,
    %   @inversion, @insertion} (all in ypea.operators).

    properties
        crossovers = {@ypea.operators.order_crossover, @ypea.operators.pmx, @ypea.operators.cycle_crossover}
        mutations = {@ypea.operators.swap, @ypea.operators.inversion, @ypea.operators.insertion}
    end

    methods
        function obj = PermutationOperators(var, varargin)
            [varargin, lists] = ypea.operators.PermutationOperators.take(varargin, ["crossovers", "mutations"]);
            obj@ypea.operators.VariableOperators(var, varargin{:});
            if isfield(lists, "crossovers")
                obj.crossovers = cellify(lists.crossovers);
            end
            if isfield(lists, "mutations")
                obj.mutations = cellify(lists.mutations);
            end
        end

        function [y1, y2] = crossover(obj, x1, x2, rng)
            L = obj.row_length();
            a = reshape(x1, [], L);
            b = reshape(x2, [], L);
            n = size(a, 1);
            which = rng.index(numel(obj.crossovers), n, 1);
            cuts = sort(rng.integers(0, L + 1, n, 2), 2);
            c1 = a;
            c2 = b;
            for r = 1:n
                op = obj.crossovers{which(r)};
                i = cuts(r, 1);
                j = cuts(r, 2);
                c1(r, :) = op(a(r, :), b(r, :), i, j);
                c2(r, :) = op(b(r, :), a(r, :), i, j);
            end
            y1 = reshape(c1, size(x1));
            y2 = reshape(c2, size(x2));
        end

        function y = mutate(obj, x, rng)
            L = obj.row_length();
            a = reshape(x, [], L);
            n = size(a, 1);
            if L < 2
                y = x;
                return
            end
            which = rng.index(numel(obj.mutations), n, 1);
            i = rng.index(L, n, 1);
            j = mod(i + rng.integers(0, L - 1, n, 1), L) + 1;   % a position other than i
            out = a;
            for r = 1:n
                op = obj.mutations{which(r)};
                out(r, :) = op(a(r, :), i(r), j(r), rng);
            end
            y = reshape(out, size(x));
        end
    end

    methods (Access = protected)
        function L = row_length(obj)
            L = obj.var.n;
        end
    end

    methods (Static, Hidden)
        function [args, found] = take(args, names)
            % remove the name-value pairs listed in names from args
            found = struct();
            k = 1;
            while k < numel(args)
                key = args{k};
                if (ischar(key) || (isstring(key) && isscalar(key))) && any(names == string(key))
                    found.(string(key)) = args{k + 1};
                    args(k:k + 1) = [];
                else
                    k = k + 2;
                end
            end
        end
    end
end

function c = cellify(list)
if iscell(list)
    c = reshape(list, 1, []);
else
    c = {list};
end
end
