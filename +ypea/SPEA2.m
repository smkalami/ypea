classdef SPEA2 < ypea.Algorithm
    %SPEA2 Strength Pareto Evolutionary Algorithm 2.
    %   SPEA2 keeps a population of pop_size solutions and an archive of
    %   archive_size. Each iteration:
    %
    %   1. Fitness: every solution of the population and the archive gets
    %      R(i) + D(i), smaller is better. The strength S(i) counts the
    %      solutions that i dominates, the raw fitness R(i) adds up the
    %      strengths of the solutions that dominate i (0 for a non-dominated
    %      one), and the density D(i) = 1 / (sigma_k + 2) uses the distance
    %      sigma_k in objective space to the k-th nearest other solution,
    %      with k = floor(sqrt(population plus archive size)). D is below
    %      1/2, so a non-dominated solution has a fitness below 1.
    %   2. Environmental selection: the non-dominated solutions (fitness
    %      below 1) form the next archive. When they are too few, the best
    %      dominated ones by fitness fill it. When they are too many, the
    %      truncation operator removes, one at a time, the solution closest
    %      to another one (ties broken by the second closest distance, and so
    %      on), which keeps the boundary solutions.
    %   3. Mating: binary tournaments with replacement on the archive, by
    %      fitness, fill the mating pool.
    %   4. Variation: crossover and mutation of the pool give the next
    %      population.
    %
    %   Settings
    %   pop_size      The population size N (default 100).
    %   archive_size  The archive size. Empty (the default) uses pop_size.
    %   crossover     A ypea.operators.Crossover or empty. The default (empty)
    %                 is simulated binary crossover with index 20,
    %                 ypea.operators.SBX(). Its rate 0.9 is the NSGA-II
    %                 setting, because the report gives none.
    %   mutation      A ypea.operators.Mutation or empty. The default (empty)
    %                 is polynomial mutation, ypea.operators.PolynomialMutation()
    %                 (index 20 and rate 1/n, the NSGA-II settings).
    %   space, operators  Native operators, as in ypea.NSGAII.
    %   max_archive   The largest size of Result.front (default empty, no
    %                 limit). It is separate from the algorithm's own archive
    %                 of archive_size.
    %
    %   Constraints use the problem's rule, constrained domination by default.
    %
    %   Reference: E. Zitzler, M. Laumanns and L. Thiele (2001), SPEA2:
    %   Improving the strength Pareto evolutionary algorithm, TIK-Report 103,
    %   ETH Zurich.

    properties (Constant)
        name = "Strength Pareto Evolutionary Algorithm 2"
        short_name = "SPEA2"
    end

    properties
        archive_size = []
        crossover = []
        mutation = []
        space = "auto"
        operators = []
        max_archive = []
    end

    properties (SetAccess = protected, Transient)
        archive = []  % the algorithm's archive, a ypea.Population
        fitness = []  % the fitness of each archive member, smaller is better
    end

    properties (Access = protected, Transient)
        cross_ = []
        mutate_ = []
    end

    methods
        function obj = SPEA2(varargin)
            obj@ypea.Algorithm(varargin{:});
            obj.objectives = "multi";
        end

        function validate(obj)
            validate@ypea.Algorithm(obj);
            ypea.internal.check(isempty(obj.archive_size) || ypea.internal.is_int(obj.archive_size, 1), ...
                "archive_size must be a positive integer or empty");
            ypea.operators.check_space(obj);
        end
    end

    methods (Static)
        function d = distances(F)
            %DISTANCES Euclidean distances between the rows of F (n x m), infinite to
            %   itself and where a value is not finite.
            F = double(F);
            n = size(F, 1);
            d = zeros(n);
            for k = 1:size(F, 2)
                d = d + (F(:, k) - F(:, k)') .^ 2;
            end
            d = sqrt(d);
            d(isnan(d)) = Inf;
            d(1:n + 1:end) = Inf;
        end

        function fit = spea2_fitness(dom, F, k)
            %SPEA2_FITNESS SPEA2 fitness R(i) + D(i), smaller is better, a column.
            %   dom(i, j) is true when i dominates j, and F (n x m) holds the
            %   objective values. The strength S(i) is the number of solutions i
            %   dominates, the raw fitness R(i) the sum of the strengths of the
            %   solutions that dominate i, and the density D(i) = 1 / (sigma_k + 2),
            %   where sigma_k is the distance in objective space from i to its k-th
            %   nearest other solution. k defaults to floor(sqrt(n)).
            %   Zitzler et al. (2001), Section 3.1.
            dom = logical(dom);
            n = size(dom, 1);
            strength = sum(dom, 2);
            fit = double(dom') * strength;
            if n < 2
                return
            end
            if nargin < 3 || isempty(k)
                k = floor(sqrt(n));
            end
            k = min(max(k, 1), n - 1);
            sigma = sort(ypea.SPEA2.distances(F), 2);
            fit = fit + 1 ./ (sigma(:, k) + 2);
        end

        function keep = truncate(F, size_)
            %TRUNCATE Indices (a column) of size_ rows of F kept by the SPEA2 truncation.
            %   One row at a time is removed: the row whose distance to its nearest
            %   neighbor is the smallest, ties broken by the second nearest, and so on
            %   (distances among the rows still kept). Of rows with equal lists, the
            %   first one is removed.
            dist = ypea.SPEA2.distances(F);
            keep = (1:size(dist, 1))';
            while numel(keep) > size_
                [~, order] = sortrows(sort(dist(keep, keep), 2));
                keep(order(1)) = [];
            end
        end
    end

    methods (Access = protected)
        function check_problem(obj, problem)
            ypea.operators.check_space(obj, problem);
        end

        function initialize(obj)
            sbx = ypea.operators.SBX();
            pm = ypea.operators.PolynomialMutation();
            obj.space_used = ypea.operators.resolve_space(obj, obj.problem);
            if obj.space_used == "native"
                [obj.cross_, obj.mutate_] = ypea.operators.native_variation(obj.problem, obj.operators, ...
                    obj.crossover, obj.mutation, @(a, b, r) sbx.apply(a, b, r), @(a, r) pm.apply(a, r));
            else
                if ~isempty(obj.crossover)
                    sbx = obj.crossover;
                end
                if ~isempty(obj.mutation)
                    pm = obj.mutation;
                end
                obj.cross_ = @(a, b, r) sbx.apply(a, b, r);
                obj.mutate_ = @(a, r) pm.apply(a, r);
            end
            obj.pop = obj.initial_population();
            [obj.archive, obj.fitness] = obj.select(obj.pop);
        end

        function [archive, fit] = select(obj, union)
            % environmental selection from the union of the archive and the population
            c = obj.problem.comparator;
            dom = c.dominance(union.F, union.V, union.F, union.V);
            Fm = c.sign .* union.F;
            fit = ypea.SPEA2.spea2_fitness(dom, Fm);
            size_ = obj.archive_size;
            if isempty(size_)
                size_ = obj.pop_size;
            end
            nondom = find(fit < 1);
            if numel(nondom) > size_
                chosen = nondom(ypea.SPEA2.truncate(Fm(nondom, :), size_));
            else
                [~, order] = sort(fit, 1);
                chosen = order(1:min(size_, end));
            end
            archive = union.rows(chosen);
            fit = fit(chosen);
        end

        function iterate(obj)
            n = obj.pop_size;
            a = length(obj.archive);
            pairs = floor((n + 1) / 2);
            % binary tournaments on the archive: the first wins ties
            first = obj.rng.index(a, 2 * pairs, 1);
            second = obj.rng.index(a, 2 * pairs, 1);
            winner = first;
            beaten = obj.fitness(first) > obj.fitness(second);
            winner(beaten) = second(beaten);
            X = obj.archive.X(winner, :);
            cross = obj.cross_;
            mutate = obj.mutate_;
            [c1, c2] = cross(X(1:pairs, :), X(pairs + 1:end, :), obj.rng);
            children = [c1; c2];
            obj.pop = obj.evaluate(mutate(children(1:n, :), obj.rng));
            [obj.archive, obj.fitness] = obj.select(ypea.Population.concat(obj.archive, obj.pop));
        end
    end
end
