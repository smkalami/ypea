classdef (Abstract) AntColony < ypea.Algorithm
    %ANTCOLONY Base class of the classic ant colony algorithms (ypea.AntSystem,
    %   ypea.AntColonySystem, ypea.MaxMinAntSystem).
    %
    %   Each iteration pop_size ants build solutions step by step
    %   (ypea.internal.Construction). A step picks a choice with probability
    %   proportional to tau^alpha eta^beta, where tau is the pheromone and eta
    %   the heuristic. Deposits are 1 / f when every value so far is positive
    %   and minimized without constraints, otherwise 1 / (1 + rank) among the
    %   colony and the best so far (the best is worth 1). A run that meets a
    %   nonpositive or non-finite value or a constraint switches to ranks for
    %   good, and the trails are rescaled to match.
    %
    %   Settings shared by the ant colony algorithms
    %   pop_size      Number of ants m. Empty (default) uses the number of
    %                 choices one ant makes (cities for a tour, components for
    %                 Integer, items for Partition, summed over the variables).
    %                 ACS uses 10.
    %   alpha, beta   Weights of pheromone and heuristic.
    %   rho           Evaporation rate.
    %   heuristic     Empty (eta = 1) or a struct whose fields are variable
    %                 names, each an array of the variable's pheromone size, for
    %                 example struct("tour", 1 ./ distances): n x n for the
    %                 successor table of Permutation and Selection, k x n for the
    %                 position table, the variable's shape x values for Integer
    %                 and Binary, 1 x n for BinarySelection, n x k for Partition.
    %                 Larger is better. A cell with one array per row gives one
    %                 array per row of a variable with count. It can also be a
    %                 function of the problem that returns such a struct (or
    %                 empty), for one algorithm that runs on several problems.
    %   pheromone     "successor" (default, item j right after item i, for
    %                 tours and sequences) or "position" (item at position, for
    %                 assignment and scheduling), for Permutation and Selection.
    %   tour          false (default, a learned first item and open sequences)
    %                 or true (closed tours: a random first item, the closing
    %                 pair, and symmetric trails).
    %   order         "random" (default) or "fixed", the order in which an ant
    %                 fills positions with pheromone="position".
    %   tau0          Empty (default, the start trail of each method from the
    %                 greedy solution) or a positive number. MMAS also takes
    %                 Inf: every choice starts equal, then the trails are
    %                 clamped to tau_max.
    %
    %   The greedy solution (each step takes the largest heuristic) is
    %   evaluated once at the start. x0 solutions are also evaluated, help set
    %   the start trail, and deposit once. Real and FixedSum variables are not
    %   supported (use ypea.ACOR).

    properties
        alpha = 1
        beta = 2
        rho = 0.1
        heuristic = []
        pheromone = "successor"
        tour = false
        order = "random"
        tau0 = []
    end

    properties (SetAccess = protected, Transient)
        cons = []      % the run's ypea.internal.Construction
        tau = {}       % the trails, one table per part
        ranked = false % deposits use ranks
    end

    properties (Access = protected, Transient)
        eta = {}       % heuristic tables to the power beta
        ants = 0       % ants per colony
        ref = 1        % quality of the better of the greedy solution and x0
        trail0 = []    % the start trail (named so as not to clash with the run timer t0)
    end

    methods
        function obj = AntColony(varargin)
            obj@ypea.Algorithm(varargin{:});
        end

        function validate(obj)
            validate@ypea.Algorithm(obj);
            check = @ypea.internal.check;
            check(ypea.internal.is_real(obj.alpha, 0), "alpha must be a nonnegative number.");
            check(ypea.internal.is_real(obj.beta, 0), "beta must be a nonnegative number.");
            check(ypea.internal.is_real(obj.rho, 0, 1) && obj.rho > 0, "rho must be in (0, 1].");
            check(isempty(obj.heuristic) || isstruct(obj.heuristic) || isa(obj.heuristic, "function_handle"), ...
                "heuristic must be empty, a struct of variable name to array, or a function of the problem.");
            check(any(string(obj.pheromone) == ["successor", "position"]), ...
                "pheromone must be ""successor"" or ""position"".");
            check(islogical(obj.tour) && isscalar(obj.tour), "tour must be true or false.");
            check(any(string(obj.order) == ["random", "fixed"]), "order must be ""random"" or ""fixed"".");
            check(isempty(obj.tau0) || (isnumeric(obj.tau0) && isscalar(obj.tau0) && obj.tau0 > 0), ...
                "tau0 must be empty or a positive number.");
            check(isempty(obj.tau0) || isfinite(obj.tau0) || isa(obj, "ypea.MaxMinAntSystem"), ...
                "tau0 may be Inf only for MaxMinAntSystem, which clamps it to tau_max.");
        end
    end

    methods (Abstract, Access = protected)
        t = start_trail(obj, q)
    end

    methods (Access = protected)
        function init_defaults(obj)
            obj.pop_size = [];
            obj.auto_pop_size = true;
        end

        function [cons, eta] = construction(obj, problem)
            [cons, eta] = ypea.internal.construction_tables(problem, obj.heuristic, obj.pheromone, obj.tour, obj.order, obj.short_name);
        end

        function check_problem(obj, problem)
            obj.construction(problem);  % raises for unsupported types and bad heuristics
        end

        function initialize(obj)
            obj.tau = {};
            obj.trail0 = [];
            [obj.cons, e] = obj.construction(obj.problem);
            obj.eta = cellfun(@(t) t .^ obj.beta, e, "UniformOutput", false);
            if isempty(obj.pop_size)
                obj.ants = obj.cons.steps;
            else
                obj.ants = obj.pop_size;
            end
            start = obj.evaluate(obj.cons.build(obj.eta, 1, obj.rng, 1));
            seed_pop = [];
            if ~isempty(obj.x0_codes)
                seed_pop = obj.evaluate(obj.x0_codes);
                start = ypea.Population.concat(start, seed_pop);
            end
            valid = ypea.internal.AntColony.valid_rows(start);
            k = obj.min_keys(start);
            F = start.F(isfinite(start.V), :);
            obj.ranked = obj.constrained || any(k(valid) <= 0) || ~all(isfinite(F(:)));
            obj.ref = max(obj.quality(start), [], 1);
            if ~(obj.ref > 0)
                obj.ranked = true;
                obj.ref = 1;
            end
            if isempty(obj.tau0)
                obj.trail0 = obj.start_trail(obj.ref);
            else
                obj.trail0 = double(obj.tau0);
            end
            obj.tau = cellfun(@(t) repmat(obj.trail0, size(t)), obj.eta, "UniformOutput", false);
            if ~isempty(seed_pop)
                obj.deposit(seed_pop, obj.quality(seed_pop));
            end
            obj.pop = start;
        end

        function q = quality(obj, pop)
            %QUALITY Deposit quality of each row: 1 / f, or 1 / (1 + rank) among the rows
            %   and the best so far. 0 for rows with non-finite values.
            valid = ypea.internal.AntColony.valid_rows(pop);
            k = obj.min_keys(pop);
            if ~obj.ranked && (obj.constrained || any(k(valid) <= 0) || ~all(valid | ~isfinite(pop.V)))
                obj.ranked = true;
                for i = 1:numel(obj.tau)
                    obj.tau{i} = obj.tau{i} / obj.ref;  % 1 / f units to rank units, where the reference is worth 1
                end
                if ~isempty(obj.trail0) && isempty(obj.tau0)
                    obj.trail0 = obj.trail0 / obj.ref;
                end
                obj.ref = 1;
            end
            if obj.ranked
                best_ = obj.best;
                if isempty(best_)
                    both = pop;
                else
                    both = ypea.Population.concat(pop, best_);
                end
                r = obj.ranks(both);
                q = 1 ./ (1 + r(1:length(pop)));
            else
                q = 1 ./ k;
            end
            q(~valid) = 0;
        end

        function q = best_quality(obj)
            q = obj.quality(obj.best);
            q = q(1);
        end

        function w = weights(obj)
            % 0 * Inf gives NaN: an unreachable choice, which pick ignores
            if obj.alpha == 1
                w = cellfun(@(t, e) t .* e, obj.tau, obj.eta, "UniformOutput", false);
            else
                w = cellfun(@(t, e) t .^ obj.alpha .* e, obj.tau, obj.eta, "UniformOutput", false);
            end
        end

        function deposit(obj, pop, amounts)
            amounts = double(amounts(:));
            U = obj.cons.used(pop.X);
            for i = 1:numel(obj.tau)
                idx = U{i};
                add = accumarray(idx(:), repmat(amounts, size(idx, 2), 1), [numel(obj.tau{i}), 1]);
                obj.tau{i} = obj.tau{i} + reshape(add, size(obj.tau{i}));
            end
        end

        function evaporate(obj)
            for i = 1:numel(obj.tau)
                obj.tau{i} = obj.tau{i} * (1 - obj.rho);
            end
        end

        function pop = colony(obj, q0, on_step)
            if nargin < 2
                q0 = 0;
            end
            if nargin < 3
                on_step = [];
            end
            pop = obj.evaluate(obj.cons.build(obj.weights(), obj.ants, obj.rng, q0, on_step));
        end
    end

    methods (Static, Access = protected)
        function tf = valid_rows(pop)
            tf = isfinite(pop.V) & all(isfinite(pop.F), 2);
        end
    end
end
