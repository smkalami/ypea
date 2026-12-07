classdef (Abstract) NSGACore < ypea.Algorithm
    %NSGACORE The parts NSGA-II and NSGA-III share (see ypea.NSGAII and ypea.NSGAIII).
    %   MATLAB cannot redefine the name constants in a subclass of a finished
    %   class, so both algorithms derive from this one. It runs NSGA-II.

    properties
        crossover = []
        mutation = []
        space = "auto"
        operators = []
        max_archive = []
    end

    properties (SetAccess = protected, Transient, Hidden)
        cx = []          % the code crossover of the run (the paper's SBX by default)
        mut = []         % the code mutation of the run
        rank_ = []       % front of each member of the population, from 0
        crowd = []       % crowding distance of each member
    end

    properties (Access = protected, Transient)
        cross_fn = []    % [y1, y2] = cross_fn(x1, x2, rng) on whole codes
        mutate_fn = []   % y = mutate_fn(x, rng)
        n = []           % population size of the run
    end

    methods
        function obj = NSGACore(varargin)
            obj@ypea.Algorithm(varargin{:});
        end

        function validate(obj)
            validate@ypea.Algorithm(obj);
            ypea.operators.check_space(obj);
        end
    end

    methods (Access = protected)
        function init_defaults(obj)
            obj.objectives = "multi";
        end

        function [cx, mut] = default_operators(obj) %#ok<MANU>
            %DEFAULT_OPERATORS The paper's operators, used when crossover or mutation is empty.
            cx = ypea.operators.SBX(eta=20, prob=0.9);
            mut = ypea.operators.PolynomialMutation(eta=20);
        end

        function check_problem(obj, problem)
            ypea.operators.check_space(obj, problem);
        end

        function initialize(obj)
            [cx_, mut_] = obj.default_operators();
            obj.space_used = ypea.operators.resolve_space(obj, obj.problem);
            if ~isempty(obj.crossover) && obj.space_used == "encoded"
                cx_ = obj.crossover;
            end
            if ~isempty(obj.mutation) && obj.space_used == "encoded"
                mut_ = obj.mutation;
            end
            obj.cx = cx_;
            obj.mut = mut_;
            if obj.space_used == "native"
                [obj.cross_fn, obj.mutate_fn] = ypea.operators.native_variation(obj.problem, obj.operators, ...
                    obj.crossover, obj.mutation, @(a, b, r) cx_.apply(a, b, r), @(a, r) mut_.apply(a, r));
            else
                obj.cross_fn = @(a, b, r) cx_.apply(a, b, r);
                obj.mutate_fn = @(a, r) mut_.apply(a, r);
            end
            obj.n = obj.population_size();
            obj.pop = obj.initial_population(obj.n);
            [obj.rank_, obj.crowd] = obj.rank_and_crowd(obj.pop);
        end

        function iterate(obj)
            n_ = obj.n;
            idx = obj.select_parents(2 * ceil(n_ / 2));
            [y1, y2] = obj.cross_fn(obj.pop.X(idx(1:2:end), :), obj.pop.X(idx(2:2:end), :), obj.rng);
            y = zeros(2 * size(y1, 1), obj.dim);
            y(1:2:end, :) = y1;
            y(2:2:end, :) = y2;
            off = obj.evaluate(obj.mutate_fn(y(1:n_, :), obj.rng));
            obj.survive(ypea.Population.concat(obj.pop, off));
        end

        function n_ = population_size(obj)
            %POPULATION_SIZE The population size of the run.
            n_ = obj.pop_size;
        end

        function idx = select_parents(obj, k)
            %SELECT_PARENTS Indices of k parents (pairs are taken in order).
            idx = ypea.nsga.crowded_tournament(obj.rng, obj.rank_, obj.crowd, k);
        end

        function [rank, crowd] = rank_and_crowd(obj, pop)
            rank = obj.nondominated_sort(pop);
            crowd = obj.crowding_distance(pop, rank);
        end

        function survive(obj, merged)
            %SURVIVE Elitist selection of the next population from parents and children.
            [rank, crowd_] = obj.rank_and_crowd(merged);
            [~, order] = sortrows([rank, -crowd_]);  % by front, then the largest distance first
            keep = order(1:obj.n);
            obj.pop = merged.rows(keep);
            obj.rank_ = rank(keep);
            obj.crowd = crowd_(keep);
        end
    end
end
