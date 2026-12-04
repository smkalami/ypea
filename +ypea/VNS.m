classdef VNS < ypea.internal.LocalSearch
    %VNS Variable neighborhood search (Mladenovic and Hansen 1997, Hansen and Mladenovic 2003).
    %   Each iteration shakes the current solution with k random moves of
    %   the basic move kind (the first kind of each variable) and improves
    %   the result with a local search. If the result is better, it becomes
    %   the current solution and k goes back to 1. Otherwise k grows by 1,
    %   and after k_max it starts again at 1. With shaking="distinct" the k
    %   moves change different elements (items, positions or components), so
    %   the shaken solution is k moves away.
    %
    %   Variants:
    %   "basic" (default)  The local search is hill climbing over all move kinds.
    %   "general"          The local search is variable neighborhood descent
    %                      (VND). It tries the move kinds in order (moves sets
    %                      the order, the default for permutations is swap,
    %                      insertion, inversion) and goes back to the first kind
    %                      after every improvement.
    %   "reduced"          No local search, only shaking.
    %
    %   The local search runs to a local optimum, with first or best
    %   improvement (improvement). With Real variables it then halves the
    %   step, down to step_min.
    %
    %   Settings
    %   variant         "basic" (default), "general" or "reduced".
    %   k_max           Largest number of shaking moves: an integer (default 5)
    %                   or "size" (the number of elements, items or components).
    %   shaking         "distinct" (default) or "random" (k moves that may
    %                   repeat elements).
    %   improvement     "first" (default) or "best" improvement in the local search.
    %   batch           Neighbors evaluated together with first improvement
    %                   (default 10, see ypea.HillClimbing).
    %   candidate_size, moves, real_moves, step, step_min  As in
    %                   ypea.HillClimbing (default 1000, all kinds,
    %                   "coordinate", 0.1, 1e-8).
    %   and the common settings of ypea.Algorithm (pop_size is 1).
    %
    %   References: N. Mladenovic and P. Hansen, "Variable neighborhood
    %   search", Computers and Operations Research 24(11), 1997, 1097 to
    %   1100. P. Hansen and N. Mladenovic, "Variable neighborhood search",
    %   in Handbook of Metaheuristics, 2003, 145 to 184. P. Hansen and N.
    %   Mladenovic, "Variable neighborhood search: principles and
    %   applications", European Journal of Operational Research 130, 2001,
    %   449 to 467.

    properties (Constant)
        name = "Variable Neighborhood Search"
        short_name = "VNS"
    end

    properties
        variant = "basic"
        k_max = 5
        shaking = "distinct"
        improvement = "first"
        batch = 10
        step_min = 1e-8
    end

    properties (Access = protected, Transient)
        k = 1
        k_limit = 5
    end

    methods
        function obj = VNS(varargin)
            obj@ypea.internal.LocalSearch(varargin{:});
        end

        function validate(obj)
            validate@ypea.internal.LocalSearch(obj);
            check = @ypea.internal.check;
            check(any(string(obj.variant) == ["basic", "general", "reduced"]), ...
                "variant must be ""basic"", ""general"" or ""reduced"".");
            check(ypea.internal.is_int(obj.k_max, 1) || ((isstring(obj.k_max) || ischar(obj.k_max)) ...
                && string(obj.k_max) == "size"), "k_max must be a positive integer or ""size"".");
            check(any(string(obj.shaking) == ["distinct", "random"]), "shaking must be ""distinct"" or ""random"".");
            check(any(string(obj.improvement) == ["first", "best"]), "improvement must be ""first"" or ""best"".");
            check(ypea.internal.is_int(obj.batch, 1), "batch must be a positive integer.");
            check(ypea.internal.is_real(obj.step_min, 0) && obj.step_min > 0 && obj.step_min <= obj.step, ...
                "step_min must be in (0, step].");
        end
    end

    methods (Access = protected)
        function initialize(obj)
            initialize@ypea.internal.LocalSearch(obj);
            obj.k = 1;
            if isnumeric(obj.k_max)
                obj.k_limit = obj.k_max;
            else
                n = 0;
                for v = 1:numel(obj.nb.parts)
                    n = n + obj.nb.parts{v}.row_size * obj.nb.parts{v}.rows;
                end
                obj.k_limit = max(1, n);
            end
            if obj.variant ~= "reduced"
                obj.pop = obj.vns_descend(obj.pop);
            end
        end

        function pop = vns_descend(obj, pop)
            if obj.variant == "basic"
                levels = {[]};
            else
                levels = num2cell(1:obj.nb.levels);
            end
            pop = obj.descend(pop, string(obj.improvement), obj.batch, levels);
        end

        function iterate(obj)
            if obj.lost()  % a non-finite current solution tells nothing about its neighbors: start elsewhere
                obj.restarts = obj.restarts + 1;
                trial = obj.random_population(1);
            else
                code = obj.nb.random_moves(obj.pop.X(1, :), obj.k, obj.rng, obj.shaking == "distinct", 1);
                trial = obj.evaluate(code);
            end
            if obj.variant ~= "reduced"
                trial = obj.vns_descend(trial);
            end
            if obj.better(trial, obj.pop)
                obj.pop = trial;
                obj.k = 1;
            elseif obj.k < obj.k_limit
                obj.k = obj.k + 1;
            else
                obj.k = 1;
            end
        end
    end
end
