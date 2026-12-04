classdef HillClimbing < ypea.internal.LocalSearch
    %HILLCLIMBING Hill climbing (local search) with random restarts.
    %   The current solution moves to an improving neighbor: the first one
    %   found (improvement="first", neighbors tried in random order, batch
    %   at a time) or the best of the candidate list ("best"). The candidate
    %   list is the whole neighborhood when it has at most candidate_size
    %   moves, otherwise a random sample of that size. With Real variables,
    %   a local optimum halves the step, down to step_min. At a local
    %   optimum the search restarts from a random solution (restart=true) or
    %   stops with the stop reason "local_optimum". The best solution is kept
    %   across restarts, and the number of restarts is in result.extra.
    %
    %   One iteration evaluates one batch of neighbors (the whole candidate
    %   list with improvement="best"). ypea.HC is a short name.
    %
    %   Settings
    %   improvement     "first" (default) or "best" improvement.
    %   batch           Neighbors evaluated together with first improvement
    %                   (default 10). batch=1 gives slightly better results per
    %                   evaluation and suits expensive objectives, but is
    %                   several times slower when evaluations are cheap.
    %   candidate_size  Most neighbors per pass (default 1000).
    %   moves           The move kinds of each variable (default: all), see
    %                   ypea.internal.LocalSearch.
    %   real_moves      "coordinate" (default) or "gaussian".
    %   step            First Real step as a fraction of each range (default 0.1).
    %   step_min        Smallest Real step (default 1e-8).
    %   restart         Restart at a local optimum (default true).
    %   and the common settings of ypea.Algorithm (pop_size is 1).
    %
    %   Reference: P. Hansen and N. Mladenovic, "Variable neighborhood
    %   search", in Handbook of Metaheuristics, 2003, Section 2 (first and
    %   best improvement).

    properties (Constant)
        name = "Hill Climbing"
        short_name = "HC"
    end

    properties
        improvement = "first"
        batch = 10
        step_min = 1e-8
        restart = true
    end

    properties (Access = protected, Transient)
        scan = []       % the current pass
        next_codes = [] % the next batch of neighbors
        has_next = false
    end

    methods
        function obj = HillClimbing(varargin)
            obj@ypea.internal.LocalSearch(varargin{:});
        end

        function validate(obj)
            validate@ypea.internal.LocalSearch(obj);
            check = @ypea.internal.check;
            check(any(string(obj.improvement) == ["first", "best"]), "improvement must be ""first"" or ""best"".");
            check(ypea.internal.is_int(obj.batch, 1), "batch must be a positive integer.");
            check(ypea.internal.is_real(obj.step_min, 0) && obj.step_min > 0 && obj.step_min <= obj.step, ...
                "step_min must be in (0, step].");
            check(islogical(obj.restart) && isscalar(obj.restart), "restart must be true or false.");
        end
    end

    methods (Access = protected)
        function initialize(obj)
            initialize@ypea.internal.LocalSearch(obj);
            obj.start_scan();
        end

        function start_scan(obj)
            obj.scan = obj.scan_start(obj.pop, string(obj.improvement), obj.batch, []);
            obj.advance();
        end

        function advance(obj)
            done = false;
            obj.next_codes = [];
            while ~done && isempty(obj.next_codes)
                [obj.next_codes, obj.scan, done] = obj.scan_next(obj.scan);
            end
            obj.has_next = ~done;
        end

        function iterate(obj)
            while ~obj.has_next  % local optimum: smaller step, restart or stop
                if obj.nb.has_real && obj.nb.step / 2 >= obj.step_min
                    obj.nb.step = obj.nb.step / 2;
                elseif ~obj.restart
                    obj.request_stop("local_optimum");
                    return
                else
                    obj.restarts = obj.restarts + 1;
                    obj.nb.step = obj.step;
                    obj.pop = obj.random_population(1);
                    obj.start_scan();
                    return
                end
                obj.start_scan();
            end
            trial = obj.evaluate(obj.next_codes);
            good = find(obj.better(trial, obj.pop));
            if ~isempty(good)
                if obj.improvement == "best"
                    obj.pop = trial.rows(obj.argbest(trial));
                else
                    obj.pop = trial.rows(good(1));
                end
                obj.start_scan();
            elseif obj.lost() && obj.restart  % no information around a non-finite solution
                obj.has_next = false;
                obj.nb.step = obj.step_min;
            else
                obj.advance();
            end
        end
    end
end
