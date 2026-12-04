classdef (Abstract) LocalSearch < ypea.Algorithm
    %LOCALSEARCH Base class of the methods that move one solution through its
    %   neighborhood (ypea.neighborhoods). They keep one current solution,
    %   so pop_size is 1.
    %
    %   Settings shared by the local search methods
    %   moves           The move kinds of each variable: empty (default,
    %                   every kind of ypea.neighborhoods) or a struct whose
    %                   fields are variable names or type names, each with
    %                   its kinds, for example struct("Permutation",
    %                   "inversion"). A variable name comes before a type name.
    %   candidate_size  Most neighbors per pass, a random sample when the
    %                   neighborhood is larger (default 1000).
    %   real_moves      "coordinate" (default, one component moves by plus or
    %                   minus the step) or "gaussian" (all components get
    %                   Gaussian noise of that size).
    %   step            First Real step as a fraction of each range (default 0.1).

    properties
        moves = []
        candidate_size = 1000
        real_moves = "coordinate"
        step = 0.1
    end

    properties (SetAccess = protected, Transient)
        restarts = 0  % restarts so far in the current run
    end

    properties (Access = protected, Transient)
        nb = []  % the run's ypea.neighborhoods.ProblemNeighborhood
    end

    methods
        function obj = LocalSearch(varargin)
            obj@ypea.Algorithm(varargin{:});
        end

        function validate(obj)
            validate@ypea.Algorithm(obj);
            check = @ypea.internal.check;
            check(obj.pop_size == 1, obj.short_name + " improves one solution, so pop_size must be 1.");
            check(isempty(obj.moves) || isstruct(obj.moves), ...
                "moves must be a struct of variable or type names to move kinds, or empty.");
            check(ypea.internal.is_int(obj.candidate_size, 1), "candidate_size must be a positive integer.");
            check(any(string(obj.real_moves) == ["coordinate", "gaussian"]), ...
                "real_moves must be ""coordinate"" or ""gaussian"".");
            check(ypea.internal.is_real(obj.step, 0, 1) && obj.step > 0, "step must be in (0, 1].");
        end
    end

    methods (Access = protected)
        function init_defaults(obj)
            obj.pop_size = 1;
            obj.memetic = false;
        end

        function check_problem(obj, problem)
            obj.make_neighborhood(problem);  % raises for unknown move kinds or types
        end

        function nb = make_neighborhood(obj, problem, inversion_attribute)
            if nargin < 3
                inversion_attribute = "edges";
            end
            nb = ypea.neighborhoods.ProblemNeighborhood(problem, obj.moves, real_moves=obj.real_moves, ...
                step=obj.step, inversion_attribute=inversion_attribute);
        end

        function initialize(obj)
            obj.nb = obj.make_neighborhood(obj.problem);
            obj.restarts = 0;
            obj.pop = obj.initial_population(1);
        end

        function extra = result_extra(obj)
            extra = struct("restarts", obj.restarts);
        end

        function tf = lost(obj)
            % true when the current solution has a non-finite objective value (stored as the worst)
            tf = ~all(isfinite(obj.pop.F(:)));
        end

        function tf = stopped(obj)
            tf = obj.evaluator.stop_reason ~= "";
        end

        function s = min_step(obj)
            % the smallest Real step of the descents (step_min)
            s = obj.step_min;
        end

        function S = scan_start(obj, pop, improvement, batch, level)
            % the neighbors of one pass, as code batches: the whole candidate list at once
            % ("best"), or batch at a time in random order ("first"). A neighborhood larger
            % than candidate_size is sampled batch by batch, so a pass that finds an
            % improvement early draws only what it evaluates.
            code = pop.X(1, :);
            values = obj.nb.values(code);
            size_ = obj.nb.pass_size(values, level);
            S = struct("list", true, "codes", [], "pos", 0, "step", batch, "code", code, ...
                "drawn", 0, "limit", 0, "batch", batch, "level", level);
            S.values = {values};
            if improvement == "best" || size_ <= obj.candidate_size
                [~, S.codes] = obj.nb.candidates(code, values, obj.candidate_size, obj.rng, level, ...
                    improvement == "first");
                if improvement == "best"
                    S.step = max(size(S.codes, 1), 1);
                end
            else
                S.list = false;
                S.limit = min(obj.candidate_size, size_);
            end
        end

        function [codes, S, done] = scan_next(obj, S)
            codes = [];
            done = false;
            if S.list
                n = size(S.codes, 1);
                if S.pos >= n
                    done = true;
                    return
                end
                codes = S.codes(S.pos + 1:min(S.pos + S.step, n), :);
                S.pos = S.pos + S.step;
                return
            end
            if S.drawn >= S.limit
                done = true;
                return
            end
            n = min(S.batch, S.limit - S.drawn);
            S.drawn = S.drawn + n;
            [~, codes] = obj.nb.candidates(S.code, S.values{1}, n, obj.rng, S.level);
        end

        function new = improve_once(obj, pop, improvement, batch, level)
            % one pass over the neighbors of pop: the first improving one or the best one,
            % [] at a local optimum
            new = [];
            S = obj.scan_start(pop, improvement, batch, level);
            while true
                [codes, S, done] = obj.scan_next(S);
                if done || obj.stopped()
                    return
                end
                if isempty(codes)
                    continue
                end
                trial = obj.evaluate(codes);
                i = obj.argbest(trial);
                if obj.better(trial.rows(i), pop)
                    if improvement == "first"
                        i = find(obj.better(trial, pop), 1);
                    end
                    new = trial.rows(i);
                    return
                end
            end
        end

        function pop = descend(obj, pop, improvement, batch, levels)
            % local search from pop to a local optimum, or until the budget ends. With several
            % levels (move kinds, VND), it goes back to the first level after each improvement.
            % With Real variables, a local optimum halves the step down to step_min.
            if nargin < 5
                levels = {[]};
            end
            while true
                level = 1;
                while level <= numel(levels) && ~obj.stopped()
                    new = obj.improve_once(pop, improvement, batch, levels{level});
                    if isempty(new)
                        level = level + 1;
                    else
                        pop = new;
                        level = 1;
                    end
                end
                if obj.stopped() || ~(obj.nb.has_real && obj.nb.step / 2 >= obj.min_step())
                    break
                end
                obj.nb.step = obj.nb.step / 2;
            end
            obj.nb.step = obj.step;
        end
    end
end
