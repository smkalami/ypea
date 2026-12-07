classdef GRASP < ypea.internal.LocalSearch
    %GRASP Greedy randomized adaptive search procedure (Feo and Resende 1995).
    %   Each iteration builds one solution step by step and improves it with a
    %   local search (hill climbing over all move kinds, first or best
    %   improvement). A step chooses uniformly among the restricted candidate
    %   list: the allowed choices whose greedy value is at least g_max - alpha
    %   (g_max - g_min). alpha 0 is greedy, 1 is random. The greedy values come
    %   from heuristic, in the format of the ant colony algorithms (see
    %   ypea.internal.AntColony), and for sequences they depend on the item
    %   placed last. Without a heuristic every choice has the same value, and
    %   GRASP becomes a random restart local search. The best solution over
    %   all iterations is the result. x0 is improved first, before the first
    %   construction.
    %
    %   Like the ant colony algorithms, it builds discrete solutions: Real and
    %   FixedSum variables are not supported.
    %
    %   Settings
    %   heuristic     Empty, a struct of variable name to array, or a function
    %                 of the problem that returns one (as in the ant colony
    %                 algorithms).
    %   alpha         Empty (default, a new alpha drawn uniformly in [0, 1] for
    %                 each construction, as in later GRASP work) or a fixed
    %                 value in [0, 1].
    %   pheromone, tour, order  The construction tables, as in the ant colony
    %                 algorithms (the name "pheromone" is kept so both use the
    %                 same tables).
    %   improvement   "first" (default) or "best" improvement in the local search.
    %   batch, candidate_size, moves, step, real_moves  As in ypea.HillClimbing.
    %   and the common settings of ypea.Algorithm (pop_size is 1).
    %
    %   References: T. A. Feo and M. G. C. Resende, "Greedy randomized adaptive
    %   search procedures", Journal of Global Optimization 6, 1995, 109 to
    %   133. M. G. C. Resende and C. C. Ribeiro, "Greedy randomized adaptive
    %   search procedures", in Handbook of Metaheuristics, 2003, 219 to 249.

    properties (Constant)
        name = "Greedy Randomized Adaptive Search Procedure"
        short_name = "GRASP"
    end

    properties
        heuristic = []
        alpha = []
        pheromone = "successor"
        tour = false
        order = "random"
        improvement = "first"
        batch = 10
    end

    properties (SetAccess = protected, Transient)
        cons = []
    end

    properties (Access = protected, Transient)
        greedy = {}
    end

    methods
        function obj = GRASP(varargin)
            obj@ypea.internal.LocalSearch(varargin{:});
        end

        function validate(obj)
            validate@ypea.internal.LocalSearch(obj);
            check = @ypea.internal.check;
            check(isempty(obj.heuristic) || isstruct(obj.heuristic) || isa(obj.heuristic, "function_handle"), ...
                "heuristic must be empty, a struct of variable name to array, or a function of the problem.");
            check(isempty(obj.alpha) || ypea.internal.is_real(obj.alpha, 0, 1), "alpha must be empty or in [0, 1].");
            check(any(string(obj.pheromone) == ["successor", "position"]), ...
                "pheromone must be ""successor"" or ""position"".");
            check(islogical(obj.tour) && isscalar(obj.tour), "tour must be true or false.");
            check(any(string(obj.order) == ["random", "fixed"]), "order must be ""random"" or ""fixed"".");
            check(any(string(obj.improvement) == ["first", "best"]), "improvement must be ""first"" or ""best"".");
            check(ypea.internal.is_int(obj.batch, 1), "batch must be a positive integer.");
        end
    end

    methods (Access = protected)
        function s = min_step(obj)
            s = obj.step;  % discrete variables only: the Real step never halves
        end

        function [cons, tables] = construction(obj, problem)
            [cons, tables] = ypea.internal.construction_tables(problem, obj.heuristic, obj.pheromone, ...
                obj.tour, obj.order, obj.short_name);
        end

        function check_problem(obj, problem)
            check_problem@ypea.internal.LocalSearch(obj, problem);
            obj.construction(problem);
        end

        function initialize(obj)
            obj.nb = obj.make_neighborhood(obj.problem);
            obj.restarts = 0;
            [obj.cons, obj.greedy] = obj.construction(obj.problem);
            if ~isempty(obj.x0_codes)
                obj.pop = obj.descend(obj.initial_population(1), string(obj.improvement), obj.batch);
            else
                obj.pop = [];
                obj.iterate();
            end
        end

        function extra = result_extra(~)
            extra = struct();
        end

        function iterate(obj)
            if isempty(obj.alpha)
                a = obj.rng.random();
            else
                a = obj.alpha;
            end
            trial = obj.evaluate(obj.cons.build(obj.greedy, 1, obj.rng, 0, [], a));
            obj.pop = obj.descend(trial, string(obj.improvement), obj.batch);
        end
    end
end
