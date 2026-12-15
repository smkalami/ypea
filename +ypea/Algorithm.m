classdef (Abstract) Algorithm < matlab.mixin.Copyable
    %ALGORITHM Base class of all algorithms.
    %   Settings are given as name-value pairs when the algorithm is made,
    %   for example ypea.RandomSearch(max_nfe=5000, pop_size=50), and can be
    %   changed later as properties. solve(problem) runs the algorithm and
    %   returns a ypea.Result.
    %
    %   Common settings
    %   max_iter      Maximum number of iterations. If empty (the default),
    %                 the run is limited only by max_nfe and max_time, and when
    %                 neither is set, max_iter is 100.
    %   pop_size      Population size.
    %   max_nfe       Maximum number of objective evaluations. Never exceeded.
    %   target        Stop when a feasible solution at least this good is found.
    %   max_time      Stop after this many seconds (checked between iterations).
    %   display       Print one line per iteration.
    %   x0            Starting solutions: code rows in [0, 1] (1 x d or k x d),
    %                 decoded solutions (structs), ypea.Individual objects, or a
    %                 ypea.Result, alone or in a cell array. They become the first
    %                 members of the initial population, and the rest is random.
    %   local_search  An algorithm, or empty (default). Makes the run memetic:
    %                 each newly evaluated solution is improved, with probability
    %                 local_search_prob (default 0.1), by a short run of this
    %                 algorithm (for example ypea.HillClimbing()) of at most
    %                 local_search_nfe evaluations (default 100), started from
    %                 it. The solution is replaced by the best of that run when
    %                 it is better. Single-solution methods and Sequence do not
    %                 take local_search.
    %
    %   During a run, callbacks can read iter, nfe, best, pop, problem,
    %   front, rng and seed.

    properties (Abstract, Constant)
        name        % full name of the algorithm
        short_name  % short name, used in results
    end

    properties
        max_iter = []  % maximum number of iterations, or [] (see the class help)
        pop_size = 100  % population size
        max_nfe = []  % maximum number of objective evaluations, or [] for no limit
        target = []  % stop when a feasible solution at least this good is found, or []
        max_time = []  % stop after this many seconds, or []
        display = false  % print one line per iteration
        x0 = []  % starting solutions, or [] (see the class help)
        local_search = []  % an algorithm that improves new solutions (a memetic run), or []
        local_search_prob = 0.1  % chance that a new solution gets a local search
        local_search_nfe = 100  % evaluations of each local search, at most
    end

    properties (SetAccess = protected, Hidden)
        objectives = "single"   % "single", "multi" or "both"
        memetic = true          % false for algorithms that cannot take local_search
        auto_pop_size = false   % true when pop_size may be empty (chosen by the algorithm)
        default_max_iter = 100  % iterations used when no limit at all is given (Sequence: none)
    end

    properties (SetAccess = protected, Transient)
        problem = []    % the problem of the current run
        seed = []       % the seed of the current run
        rng = []        % the run's ypea.Rng
        iter = 0        % the current iteration (0 during initialization)
        pop = []        % the current population
    end

    properties (Access = protected, Transient)
        evaluator = []
        x0_codes = []
        hist = zeros(0, 6)
        stop_request = ""
        t0 = []            % clock reading when the run (or stage) started
        nfe0 = 0           % evaluations already used when the run (or stage) started: progress counts from here
        space_used = ""    % the search space a "space" setting resolved to in this run, or ""
        clock = []         % the run's ypea.internal.Clock
        watching = false   % a stage of a memetic run keeps its best row in watch_best
        watch_best = []
    end

    properties (SetAccess = protected, Transient, Hidden)
        event_count = 0 % callback events of this run so far (ask and tell replays the run)
        delivered = 0   % events whose callbacks already ran in an earlier replay
    end

    properties (Dependent)
        nfe     % evaluations so far
        best    % the best solution so far, a ypea.Population of one row
        front   % the non-dominated solutions so far (several objectives)
    end

    properties (Dependent, Hidden)
        dim          % number of codes
        constrained  % true once the objective has returned constraint values
        iter_limit   % max_iter, or 100 when no limit at all is set
        full_name    % "name (short name)"
    end

    methods
        function obj = Algorithm(varargin)
            obj.init_defaults();
            obj.set_settings(varargin{:});
            obj.validate();
        end

        function result = solve(obj, problem, varargin)
            %SOLVE Solve problem and return a ypea.Result.
            %   result = alg.solve(problem, seed=1, callbacks={...}, keep_evaluations=false, parallel=false)
            %   The same integer seed gives the same result. A callback is a
            %   function of the algorithm, called after every iteration (it
            %   stops the run by returning true), or a ypea.callbacks.Callback
            %   object. With parallel=true, each batch of solutions is evaluated
            %   with parfor on the current parallel pool (MATLAB starts one if
            %   needed), for a slow objective. It needs the Parallel Computing
            %   Toolbox and runs serially without it. The result is the same as
            %   without it. Vectorized problems ignore it.
            o = ypea.internal.parse_args(varargin, string.empty, ...
                struct("seed", [], "callbacks", {{}}, "keep_evaluations", false, "parallel", false), "solve");
            obj.check(problem);
            if isempty(problem.objective)
                error("ypea:problem", "This problem has no objective: evaluate its solutions with ask_tell.");
            end
            ev = obj.new_evaluator(problem, logical(o.keep_evaluations));
            ev.parallel = logical(o.parallel) && license("test", "Distrib_Computing_Toolbox") && ~isempty(ver("parallel"));
            result = obj.run(problem, o.seed, o.callbacks, ev);
        end

        function run = ask_tell(obj, problem, varargin)
            %ASK_TELL Start a run whose solutions you evaluate yourself, and return its ypea.AskTell.
            %   run = alg.ask_tell(problem, seed=1, callbacks={...}, keep_evaluations=false)
            %   run.ask() gives the next batch of decoded solutions, run.tell(f), run.tell(f, g)
            %   or run.tell(f, g, h) takes their values, and run.result() gives the same
            %   ypea.Result that solve gives with the same values and seed. The run uses a
            %   copy of this algorithm. The problem may have no objective. See ypea.AskTell.
            o = ypea.internal.parse_args(varargin, string.empty, ...
                struct("seed", [], "callbacks", {{}}, "keep_evaluations", false), "ask_tell");
            obj.check(problem);
            run = ypea.AskTell(obj, problem, o.seed, o.callbacks, logical(o.keep_evaluations));
        end

        function p = params(obj)
            %PARAMS The settings of this algorithm, as a struct.
            p = struct();
            names = obj.setting_names();
            for k = 1:numel(names)
                p.(names(k)) = obj.(names(k));
            end
        end

        function validate(obj)
            %VALIDATE Check the settings. Subclasses extend it and call validate@ypea.Algorithm(obj).
            ypea.internal.check(isempty(obj.max_iter) || ypea.internal.is_int(obj.max_iter, 1), ...
                "max_iter must be a positive integer or empty.");
            ypea.internal.check(ypea.internal.is_int(obj.pop_size, 1) || (obj.auto_pop_size && isempty(obj.pop_size)), ...
                "pop_size must be a positive integer.");
            ypea.internal.check(isempty(obj.max_nfe) || ypea.internal.is_int(obj.max_nfe, 1), ...
                "max_nfe must be a positive integer or empty.");
            ypea.internal.check(isempty(obj.target) || ypea.internal.is_real(obj.target), ...
                "target must be a number or empty.");
            ypea.internal.check(isempty(obj.max_time) || ypea.internal.is_real(obj.max_time, 0), ...
                "max_time must be a positive number or empty.");
            ypea.internal.check(isempty(obj.local_search) || (isa(obj.local_search, "ypea.Algorithm") ...
                && isscalar(obj.local_search)), ...
                "local_search must be an algorithm, for example ypea.HillClimbing(), or empty.");
            ypea.internal.check(isempty(obj.local_search) || obj.memetic, ...
                obj.short_name + " does not take local_search.");
            ypea.internal.check(ypea.internal.is_real(obj.local_search_prob, 0, 1), ...
                "local_search_prob must be in [0, 1].");
            ypea.internal.check(ypea.internal.is_int(obj.local_search_nfe, 1), ...
                "local_search_nfe must be a positive integer.");
            ypea.internal.check(~isprop(obj, "max_archive") || isempty(obj.max_archive) ...
                || ypea.internal.is_int(obj.max_archive, 1), "max_archive must be a positive integer or empty.");
        end

        function v = get.nfe(obj)
            if isempty(obj.evaluator)
                v = 0;
            else
                v = obj.evaluator.nfe;
            end
        end

        function v = get.best(obj)
            if isempty(obj.evaluator)
                v = [];
            else
                v = obj.evaluator.best;
            end
        end

        function v = get.front(obj)
            if isempty(obj.evaluator)
                v = [];
            else
                v = obj.evaluator.archive;
            end
        end

        function v = get.dim(obj)
            v = obj.problem.code_size;
        end

        function v = get.constrained(obj)
            v = obj.evaluator.constrained;
        end

        function v = get.iter_limit(obj)
            if isempty(obj.max_iter) && isempty(obj.max_nfe) && isempty(obj.max_time)
                v = obj.default_max_iter;
            else
                v = obj.max_iter;
            end
        end

        function v = get.full_name(obj)
            v = obj.describe();
        end

        function request_stop(obj, reason)
            %REQUEST_STOP Stop the run after the current iteration, with reason as the stop reason.
            obj.stop_request = string(reason);
        end

        function n = planned_iterations(obj, evals_per_iter)
            %PLANNED_ITERATIONS Expected number of iterations, for schedules that must end with the run.
            limits = [];
            if ~isempty(obj.iter_limit)
                limits(end + 1) = obj.iter_limit;
            end
            if ~isempty(obj.max_nfe)
                limits(end + 1) = ceil(obj.max_nfe / max(evals_per_iter, 1));
            end
            if isempty(limits)
                n = obj.default_max_iter;
            else
                n = max(min(limits), 1);
            end
        end

        function p = progress(obj)
            %PROGRESS Fraction of the run used before the current iteration, from 0 to 1.
            parts = [];
            if ~isempty(obj.max_nfe)
                parts(end + 1) = (obj.nfe - obj.nfe0) / obj.max_nfe;
            end
            if ~isempty(obj.iter_limit)
                parts(end + 1) = (obj.iter - 1) / max(obj.iter_limit - 1, 1);
            end
            if ~isempty(obj.max_time)
                parts(end + 1) = obj.elapsed() / obj.max_time;
            end
            if isempty(parts)
                p = 0;
            else
                p = min(max(parts), 1);
            end
        end
    end

    methods (Abstract, Access = protected)
        initialize(obj)  % create and evaluate the first solutions
        iterate(obj)     % one iteration: create, evaluate and select new solutions
    end

    methods (Access = protected)
        function init_defaults(obj) %#ok<MANU>
            %INIT_DEFAULTS Change inherited defaults before the settings are applied (override it).
            %   MATLAB cannot redefine an inherited property, so a subclass whose
            %   pop_size is chosen by the algorithm sets obj.pop_size = [] and
            %   obj.auto_pop_size = true here. objectives and memetic are set here too.
        end

        function check_problem(obj, problem) %#ok<INUSD>
            %CHECK_PROBLEM Check settings that depend on the problem (override it).
        end

        function v = describe(obj)
            %DESCRIBE The full name, "name (short name)" (Sequence lists its stages).
            v = sprintf("%s (%s)", obj.name, obj.short_name);
        end

        function extra = result_extra(obj) %#ok<MANU>
            %RESULT_EXTRA Algorithm specific information for Result.extra (override it).
            extra = struct();
        end

        function t = elapsed(obj)
            %ELAPSED Seconds since the run (or the stage) started.
            t = obj.clock.read() - obj.t0;
        end

        function m = archive_limit(obj)
            if isprop(obj, "max_archive")
                m = obj.max_archive;
            else
                m = [];
            end
        end

        % helpers for subclasses

        function pop = evaluate(obj, X)
            %EVALUATE Evaluate codes (clipped to [0, 1]). Always returns as many rows as X.
            %   With local_search, some rows come back improved.
            pop = obj.evaluator.evaluate(X);
            if obj.watching && length(pop) > 0
                i = obj.argbest(pop);
                if isempty(obj.watch_best) || obj.better(pop.rows(i), obj.watch_best)
                    obj.watch_best = pop.rows(i);
                end
            end
            if ~isempty(obj.local_search) && obj.local_search_prob > 0
                pop = obj.improve(pop);
            end
        end

        function st = new_stage(obj, alg, watching)
            %NEW_STAGE A copy of alg (settings only, so runs stay independent) set up to run
            %   inside this run: the same problem, generator and evaluations.
            st = copy(alg);
            st.problem = obj.problem;
            st.seed = obj.seed;
            st.rng = obj.rng;
            st.evaluator = obj.evaluator;
            st.iter = 0;
            st.pop = [];
            st.hist = zeros(0, 6);
            st.stop_request = "";
            st.clock = obj.clock;
            st.t0 = obj.clock.read();
            st.nfe0 = obj.evaluator.nfe;  % progress and schedules count from the start of the stage
            st.space_used = "";
            st.x0_codes = [];
            st.watching = watching;
            st.watch_best = [];
        end

        function pop = improve(obj, pop)
            %IMPROVE The memetic step: each row of pop is improved, with probability
            %   local_search_prob, by a short run of local_search started from it, and
            %   replaced by the best solution of that run when it is better.
            ev = obj.evaluator;
            chosen = find(obj.rng.random(length(pop), 1) < obj.local_search_prob);
            for i = chosen'
                if ev.stop_reason ~= "" || ~isfinite(pop.V(i))
                    break
                end
                budget = ev.max_nfe;
                if isempty(budget)
                    ev.set_max_nfe(ev.nfe + obj.local_search_nfe);
                else
                    ev.set_max_nfe(min(budget, ev.nfe + obj.local_search_nfe));
                end
                st = obj.new_stage(obj.local_search, true);
                st.x0_codes = pop.X(i, :);
                if isempty(st.max_nfe)
                    st.max_nfe = ev.max_nfe - ev.nfe;
                end
                try
                    st.initialize();
                    while ev.stop_reason == "" && st.stop_request == "" && (isempty(st.max_iter) || st.iter < st.max_iter)
                        st.iter = st.iter + 1;
                        before = ev.nfe;
                        st.iterate();
                        if ev.nfe == before
                            break
                        end
                    end
                catch e
                    obj.end_local_budget(budget);
                    rethrow(e);
                end
                obj.end_local_budget(budget);
                if ~isempty(st.watch_best) && obj.better(st.watch_best, pop.rows(i))
                    pop.X(i, :) = st.watch_best.X;
                    pop.F(i, :) = st.watch_best.F;
                    pop.V(i) = st.watch_best.V;
                end
            end
        end

        function end_local_budget(obj, budget)
            % give the run its budget back: a local search's budget ended, not the run's
            ev = obj.evaluator;
            ev.set_max_nfe(budget);
            if ev.stop_reason == "max_nfe" && (isempty(budget) || ev.nfe < budget)
                ev.set_stop_reason("");
            end
        end

        function pop = random_population(obj, n)
            if nargin < 2
                n = obj.pop_size;
            end
            pop = obj.evaluate(obj.rng.random(n, obj.dim));
        end

        function pop = initial_population(obj, n)
            %INITIAL_POPULATION The x0 rows, then random rows up to n (pop_size).
            if nargin < 2
                n = obj.pop_size;
            end
            if isempty(obj.x0_codes)
                pop = obj.random_population(n);
                return
            end
            k = size(obj.x0_codes, 1);
            ypea.internal.check(k <= n, sprintf("x0 has %d solutions, more than the %d of the initial population.", k, n));
            pop = obj.evaluate([obj.x0_codes; obj.rng.random(n - k, obj.dim)]);
        end

        function tf = better(obj, a, b)
            %BETTER Element-wise: is a strictly better than b? A one-row population is compared with every row.
            tf = obj.problem.comparator.better(a.F, a.V, b.F, b.V);
        end

        function tf = no_worse(obj, a, b)
            tf = ~obj.better(b, a);
        end

        function idx = argsort(obj, pop)
            %ARGSORT Indices from best to worst (stable).
            idx = obj.problem.comparator.argsort(pop.F, pop.V);
        end

        function tf = dominates(obj, a, b)
            %DOMINATES Element-wise: does a dominate b? A one-row population is compared with every row.
            tf = obj.problem.comparator.dominates(a.F, a.V, b.F, b.V);
        end

        function r = nondominated_sort(obj, pop)
            %NONDOMINATED_SORT Front of each solution, 0 for the non-dominated ones (Deb et al. 2002).
            r = obj.problem.comparator.nondominated_sort(pop.F, pop.V);
        end

        function d = crowding_distance(obj, pop, ranks)
            %CROWDING_DISTANCE Crowding distance of each solution within its front (Deb et al. 2002).
            if nargin < 3
                ranks = [];
            end
            d = obj.problem.comparator.crowding_distance(pop.F, ranks);
        end

        function pop = sorted(obj, pop)
            %SORTED The population from best to worst (stable).
            pop = pop.rows(obj.argsort(pop));
        end

        function i = argbest(obj, pop)
            idx = obj.argsort(pop);
            i = idx(1);
        end

        function r = ranks(obj, pop)
            %RANKS 0 for the best solution, ties share a rank.
            r = obj.problem.comparator.ranks(pop.F, pop.V);
        end

        function k = min_keys(obj, pop)
            %MIN_KEYS Objective values turned into "smaller is better".
            k = obj.problem.comparator.sign * pop.F(:, 1);
        end

        function p = selection_probs(obj, pop, pressure)
            %SELECTION_PROBS Probabilities proportional to exp(-pressure * r), r from 0 (best) to 1 (worst).
            if nargin < 3
                pressure = 1;
            end
            r = obj.ranks(pop);
            r = r / max(length(pop) - 1, 1);
            p = exp(-pressure * r);
            p = p / sum(p);
        end
    end

    methods (Access = private)
        function set_settings(obj, varargin)
            if mod(numel(varargin), 2) ~= 0
                error("ypea:arguments", "%s: settings must come in name-value pairs.", class(obj));
            end
            names = obj.setting_names();
            for j = 1:2:numel(varargin)
                key = varargin{j};
                if ~(ischar(key) || (isstring(key) && isscalar(key))) || ~any(names == string(key))
                    error("ypea:unknownSetting", "%s has no setting named ""%s"". Settings: %s.", ...
                        class(obj), string(key), strjoin(names, ", "));
                end
                obj.(string(key)) = varargin{j + 1};
            end
        end

        function names = setting_names(obj)
            mc = metaclass(obj);
            names = strings(1, 0);
            for k = 1:numel(mc.PropertyList)
                p = mc.PropertyList(k);
                if strcmp(p.SetAccess, "public") && strcmp(p.GetAccess, "public") && ~p.Dependent ...
                        && ~p.Constant && ~p.Hidden && ~p.Transient
                    names(end + 1) = string(p.Name); %#ok<AGROW>
                end
            end
        end

    end

    methods (Access = protected)  % Sequence checks and starts its stages
        function check(obj, problem)
            if ~isa(problem, "ypea.Problem")
                error("ypea:problem", "problem must be a ypea.Problem.");
            end
            obj.validate();
            m = problem.n_obj;
            if m > 1 && obj.objectives == "single"
                error("ypea:problem", "%s solves single-objective problems, and this problem has %d objectives. " + ...
                    "Use a multi-objective algorithm, or turn the problem into a single-objective one with " + ...
                    "ypea.scalarize(problem, weights).", obj.short_name, m);
            end
            if m == 1 && obj.objectives == "multi"
                error("ypea:problem", "%s solves multi-objective problems, and this problem has one objective.", ...
                    obj.short_name);
            end
            if m > 1 && ~isempty(obj.target)
                error("ypea:problem", "target needs a single-objective problem.");
            end
            obj.start_codes(problem);
            obj.check_problem(problem);
            if ~isempty(obj.local_search)
                obj.local_search.check(problem);
            end
        end

        function X = start_codes(obj, problem)
            % x0 as codes (k x d), or []
            X = [];
            x0_ = obj.x0;
            if isempty(x0_)
                return
            end
            d = problem.code_size;
            if isnumeric(x0_)
                X = double(x0_);
                if isvector(X) && numel(X) == d
                    X = reshape(X, 1, d);
                end
            else
                if ~iscell(x0_)
                    x0_ = num2cell(x0_);
                end
                parts = cell(numel(x0_), 1);
                for k = 1:numel(x0_)
                    parts{k} = ypea.Algorithm.codes_of(x0_{k}, problem);
                end
                X = vertcat(parts{:});
            end
            ypea.internal.check(ismatrix(X) && size(X, 2) == d && size(X, 1) >= 1, ...
                sprintf("x0 must hold code rows of length %d or solutions.", d));
            ypea.internal.check(all(X(:) >= 0 & X(:) <= 1), "x0 codes must lie in [0, 1].");
        end

    end

    methods (Access = {?ypea.Algorithm, ?ypea.AskTell})
        function ev = new_evaluator(obj, problem, keep_evaluations)
            ev = ypea.internal.Evaluator(problem, obj.max_nfe, obj.target, obj.archive_limit(), keep_evaluations);
        end

        function result = run(obj, problem, seed, callbacks, evaluator, clock, delivered)
            % clock and delivered come from ask and tell, which replays the run: delivered
            % callback events (and display lines) are not repeated
            if nargin < 6
                clock = ypea.internal.Clock();
                delivered = 0;
            end
            obj.problem = problem;
            obj.seed = seed;
            obj.rng = ypea.Rng(seed);
            obj.evaluator = evaluator;
            evaluator.rng = obj.rng;
            obj.x0_codes = obj.start_codes(problem);
            obj.iter = 0;
            obj.pop = [];
            obj.hist = zeros(0, 6);
            obj.stop_request = "";
            obj.clock = clock;
            obj.t0 = clock.read();
            obj.nfe0 = 0;
            obj.space_used = "";
            obj.event_count = 0;
            obj.delivered = delivered;
            if ~iscell(callbacks)
                callbacks = {callbacks};
            end

            try
                obj.initialize();
                obj.record();
                if obj.new_event()
                    for k = 1:numel(callbacks)
                        if isa(callbacks{k}, "ypea.callbacks.Callback")
                            callbacks{k}.on_start(obj);
                        end
                    end
                end
                while true
                    stop_reason = obj.current_stop_reason();
                    if stop_reason ~= ""
                        break
                    end
                    obj.iter = obj.iter + 1;
                    nfe_before = obj.nfe;
                    obj.iterate();
                    obj.record();
                    if obj.stop_request ~= ""
                        stop_reason = obj.stop_request;
                        break
                    end
                    if obj.nfe == nfe_before
                        % settings that create no new solutions
                        stop_reason = "no_evaluations";
                        break
                    end
                    stop = false;
                    if obj.new_event()
                        if obj.display && isempty(obj.best)
                            fprintf("Iteration %d: Front size = %d, NFE = %d\n", obj.iter, length(obj.front), obj.nfe);
                        elseif obj.display
                            fprintf("Iteration %d: Best Obj. Value = %.6g, NFE = %d\n", obj.iter, obj.best.F(1), obj.nfe);
                        end
                        for k = 1:numel(callbacks)
                            stop = ypea.Algorithm.call_callback(callbacks{k}, obj) || stop;
                        end
                    end
                    if stop
                        stop_reason = "callback";
                        break
                    end
                end
            catch e
                % ask and tell ended the run from outside, in the middle of an iteration
                if e.identifier ~= "ypea:stoprun" || obj.nfe == 0
                    rethrow(e);
                end
                obj.record();
                stop_reason = string(e.message);
            end
            result = obj.make_result(stop_reason);
            if obj.new_event()
                for k = 1:numel(callbacks)
                    if isa(callbacks{k}, "ypea.callbacks.Callback")
                        callbacks{k}.on_end(obj, result);
                    end
                end
            end
        end
    end

    methods (Access = private)
        function tf = new_event(obj)
            % true when this callback event has not run yet (in an earlier replay)
            obj.event_count = obj.event_count + 1;
            tf = obj.event_count > obj.delivered;
        end

        function reason = current_stop_reason(obj)
            reason = "";
            if obj.stop_request ~= ""
                reason = obj.stop_request;
            elseif obj.evaluator.stop_reason ~= ""
                reason = obj.evaluator.stop_reason;
            elseif ~isempty(obj.iter_limit) && obj.iter >= obj.iter_limit
                reason = "max_iter";
            elseif ~isempty(obj.max_time) && obj.elapsed() >= obj.max_time
                reason = "max_time";
            end
        end

        function record(obj)
            b = obj.best;
            if isempty(b)  % several objectives: no best value, the smallest violation and the front size
                a = obj.front;
                obj.hist(end + 1, :) = [obj.iter, obj.nfe, NaN, min(a.V), obj.elapsed(), length(a)];
                return
            end
            obj.hist(end + 1, :) = [obj.iter, obj.nfe, b.F(1, 1), b.V(1), obj.elapsed(), NaN];
        end

        function result = make_result(obj, stop_reason)
            ev = obj.evaluator;
            h = obj.hist;
            history = ypea.History(h(:, 1), h(:, 2), h(:, 3), h(:, 4), h(:, 5), ...
                ev.trace_nfe, ev.trace_f, ev.trace_v);
            m = obj.problem.n_obj;
            best_ = [];
            best_feasible_ = [];
            front_ = [];
            if m == 1
                history.trace_feasible_nfe = ev.feasible_trace_nfe;
                history.trace_feasible_obj_value = ev.feasible_trace_f;
                b = ev.best;
                best_ = ypea.Individual(b.X(1, :), obj.problem.decode_one(b.X(1, :)), b.F(1, 1), b.V(1));
                b = ev.best_feasible;
                if ~isempty(b)
                    best_feasible_ = ypea.Individual(b.X(1, :), obj.problem.decode_one(b.X(1, :)), b.F(1, 1), b.V(1));
                end
            else
                history.archive_size = h(:, 6);
                history.trace_removed_nfe = ev.trace_removed;
                a = ev.archive;
                % sorted by the objectives, the first one first, each as "smaller is better"
                [~, order] = sortrows(obj.problem.comparator.sign .* a.F);
                X = a.X(order, :);
                front_ = ypea.Front(X, a.F(order, :), a.V(order), obj.problem.decode(X), ...
                    obj.problem.comparator.sense);
            end
            evaluations = [];
            if iscell(ev.log)
                if isempty(ev.log)
                    X = zeros(0, obj.dim);
                    F = zeros(0, m);
                    V = zeros(0, 1);
                else
                    batches = vertcat(ev.log{:});
                    X = vertcat(batches{:, 1});
                    F = vertcat(batches{:, 2});
                    V = vertcat(batches{:, 3});
                end
                evaluations = ypea.Evaluations((1:numel(V))', X, F, V);
            end
            result = ypea.Result();
            result.best = best_;
            result.history = history;
            result.algorithm = obj.short_name;
            result.params = obj.params();
            result.problem = obj.problem.name;
            result.seed = obj.seed;
            result.nfe = obj.nfe;
            result.iterations = obj.iter;
            result.run_time = h(end, 5);
            result.stop_reason = stop_reason;
            if m == 1
                result.optimum = obj.problem.optimum;
            end
            result.front = front_;
            result.extra = obj.result_extra();
            if obj.space_used ~= ""  % the search space a "space" setting resolved to
                result.extra.space = obj.space_used;
            end
            result.best_feasible = best_feasible_;
            result.evaluations = evaluations;
            result.constraint_scale = ev.constraint_scale;
        end
    end

    methods (Static, Access = private)
        function x = codes_of(item, problem)
            % codes of one x0 entry
            if isa(item, "ypea.Result") && isempty(item.best)  % several objectives: its front
                x = item.front.positions;
            elseif isa(item, "ypea.Result")
                x = item.best.position;
            elseif isa(item, "ypea.Individual")
                x = item.position;
            elseif isstruct(item)
                try
                    x = problem.encode(item);
                catch e
                    error("ypea:x0", "x0: a solution does not fit the problem's variables (%s).", e.message);
                end
            else
                x = double(item);
            end
            x = reshape(x, [], problem.code_size);
        end

        function stop = call_callback(cb, alg)
            % true when the callback asks to stop (it returns logical true)
            stop = false;
            if isa(cb, "ypea.callbacks.Callback")
                out = cb.on_iteration(alg);
            elseif nargout(cb) == 0
                cb(alg);
                return
            else
                try
                    out = cb(alg);
                catch e
                    if any(e.identifier == ["MATLAB:maxlhs", "MATLAB:TooManyOutputs"])
                        cb(alg);
                        return
                    end
                    rethrow(e);
                end
            end
            stop = islogical(out) && isscalar(out) && out;
        end
    end
end
