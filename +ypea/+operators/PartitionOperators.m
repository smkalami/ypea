classdef PartitionOperators < ypea.operators.PermutationOperators
    %PARTITIONOPERATORS The permutation operators on the ordering of items and separators.
    %   For Partition and BinaryPartition. The ordering is rebuilt as the
    %   variable's encode builds it: the items of group 1, then a separator,
    %   the items of group 2, and so on, so order crossover and PMX treat
    %   the separators as distinct values.

    methods
        function obj = PartitionOperators(var, varargin)
            obj@ypea.operators.PermutationOperators(var, varargin{:});
        end

        function [y1, y2] = crossover(obj, x1, x2, rng)
            [c1, c2] = crossover@ypea.operators.PermutationOperators(obj, obj.orders(x1), obj.orders(x2), rng);
            y1 = obj.values(c1, size(x1, 1));
            y2 = obj.values(c2, size(x2, 1));
        end

        function y = mutate(obj, x, rng)
            y = obj.values(mutate@ypea.operators.PermutationOperators(obj, obj.orders(x), rng), size(x, 1));
        end
    end

    methods (Access = protected)
        function L = row_length(obj)
            L = obj.var.row_code_size;
        end

        function O = orders(obj, batch)
            % one ordering per block (row), blocks of a solution one after another
            v = obj.var;
            n = size(batch, 1);
            codes = zeros(n, v.code_size);
            for i = 1:n
                codes(i, :) = v.encode(v.value_at(batch, i));
            end
            [~, O] = sort(reshape(codes', v.row_code_size, [])', 2);
        end

        function batch = values(obj, O, n)
            v = obj.var;
            L = v.row_code_size;
            R = zeros(size(O));
            for r = 1:size(O, 1)
                R(r, O(r, :)) = ((1:L) - 0.5) / L;
            end
            batch = v.decode(reshape(R', v.code_size, n)');
        end
    end
end
