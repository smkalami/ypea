classdef Population
    %POPULATION A set of solutions stored as arrays.
    %   X holds the codes in [0, 1] (n x d), F the objective values (n x m,
    %   m = 1 with one objective) and V the total constraint violation
    %   (n x 1, 0 when feasible).

    properties
        X  % codes, n x d
        F  % objective values, n x m
        V  % total constraint violation, n x 1
    end

    properties (Dependent)
        obj_value  % objective value of each row (the first column of F)
        violation  % constraint violation of each row (the same as V)
    end

    methods
        function obj = Population(X, F, V)
            if nargin == 0
                return
            end
            obj.X = double(X);
            n = size(obj.X, 1);
            if n == 0
                obj.F = zeros(0, max(size(F, 2), 1));
            else
                obj.F = reshape(double(F), n, []);
            end
            obj.V = reshape(double(V), n, 1);
        end

        function n = length(obj)
            %LENGTH Number of solutions.
            n = size(obj.X, 1);
        end

        function p = rows(obj, idx)
            %ROWS The solutions at idx (indices or a logical mask).
            p = ypea.Population(obj.X(idx, :), obj.F(idx, :), obj.V(idx));
        end

        function obj = replace(obj, mask, other)
            %REPLACE Rows where mask is true come from the same rows of other.
            obj.X(mask, :) = other.X(mask, :);
            obj.F(mask, :) = other.F(mask, :);
            obj.V(mask) = other.V(mask);
        end

        function v = get.obj_value(obj)
            v = obj.F(:, 1);
        end

        function v = get.violation(obj)
            v = obj.V;
        end
    end

    methods (Static)
        function p = concat(varargin)
            %CONCAT Join populations, in order.
            Xs = cellfun(@(q) q.X, varargin, "UniformOutput", false);
            Fs = cellfun(@(q) q.F, varargin, "UniformOutput", false);
            Vs = cellfun(@(q) q.V, varargin, "UniformOutput", false);
            p = ypea.Population(vertcat(Xs{:}), vertcat(Fs{:}), vertcat(Vs{:}));
        end
    end
end
