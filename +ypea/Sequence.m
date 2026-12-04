classdef Sequence < ypea.Algorithm
    %SEQUENCE Runs stages (algorithms) one after another, as one run.
    %   alg = ypea.Sequence({ypea.GA(), ypea.HillClimbing()}, shares=[0.8 0.2], max_nfe=20000)
    %
    %   All stages share the evaluations, the best solution, the trace and
    %   the budget, and the run gives one Result. Each stage starts from the
    %   solutions the previous stage ended with, passed as its x0: the best
    %   pop_size of its final population, or the best one when the next
    %   stage takes a single solution or chooses its own population size.
    %   x0 of the Sequence goes to the first stage.
    %
    %   A stage ends at its own max_iter, max_nfe (counted within the stage),
    %   max_time or stop request (for example a hill climbing local optimum),
    %   or when its share of the budget is used. The last stage takes the
    %   rest of the budget. A stage with no limit and no share runs the
    %   default 100 iterations, except the last one. max_nfe, max_iter,
    %   target and max_time of the Sequence are limits of the whole run.
    %   Iterations are counted across the stages.
    %
    %   Settings
    %   stages   A cell of algorithms, run in this order.
    %   shares   Empty (default, each stage ends by its own limits) or one
    %            fraction of the Sequence's max_nfe per stage, summing to 1,
    %            for example [0.8 0.2].
    %   and the common settings of ypea.Algorithm, except pop_size (set it
    %   on each stage) and local_search (each stage takes its own).
    %
    %   result.extra.stages lists each stage (numbered from 1) with the
    %   iterations and evaluations where it started and ended, its stop
    %   reason and its own extra results.

    properties (Constant)
        name = "Sequence"
        short_name = "Sequence"
    end

    properties
        stages = {}
        shares = []
    end

    properties (Access = protected, Transient)
        stage = []          % the running stage (a copy of one of stages)
        k = 0               % its number
        stage_log = []
        ends = []           % the evaluation count where each share ends
        run_max_nfe = []    % the whole run's budget
        stage_reason = ""
    end

    methods
        function obj = Sequence(varargin)
            if nargin >= 1 && ~(ischar(varargin{1}) || (isstring(varargin{1}) && isscalar(varargin{1})))
                varargin = [{"stages"}, varargin];  % the stages come first, without a name
            end
            obj@ypea.Algorithm(varargin{:});
        end

        function validate(obj)
            validate@ypea.Algorithm(obj);
            check = @ypea.internal.check;
            check(isempty(obj.pop_size), "Sequence takes no pop_size: set it on each stage.");
            s = obj.stages;
            check(iscell(s) && ~isempty(s) && all(cellfun(@(a) isa(a, "ypea.Algorithm") && isscalar(a), s)), ...
                "stages must be a non-empty cell of algorithms.");
            kinds = string(cellfun(@(a) char(a.objectives), s, "UniformOutput", false));
            single = all(kinds == "single" | kinds == "both");
            multi = all(kinds == "multi" | kinds == "both");
            if single && multi
                obj.objectives = "both";
            elseif single
                obj.objectives = "single";
            elseif multi
                obj.objectives = "multi";
            else
                obj.objectives = "none";
            end
            check(obj.objectives ~= "none", ...
                "the stages must all solve single-objective or all multi-objective problems.");
            for i = 1:numel(s)
                s{i}.validate();
            end
            if ~isempty(obj.shares)
                sh = obj.shares;
                check(isnumeric(sh) && isvector(sh) && numel(sh) == numel(s) ...
                    && all(arrayfun(@(v) ypea.internal.is_real(v, 0, 1), sh)) && abs(sum(sh) - 1) < 1e-9, ...
                    "shares must be one fraction per stage, summing to 1.");
                check(~isempty(obj.max_nfe), "shares need max_nfe.");
            end
        end
    end

    methods (Access = protected)
        function init_defaults(obj)
            obj.pop_size = [];
            obj.auto_pop_size = true;
            obj.memetic = false;         % each stage takes its own local_search
            obj.default_max_iter = [];   % without limits of its own, the stages decide when the run ends
        end

        function v = describe(obj)
            names = cellfun(@(a) char(a.short_name), obj.stages, "UniformOutput", false);
            v = "Sequence of " + strjoin(string(names), ", ");
        end

        function check_problem(obj, problem)
            for i = 1:numel(obj.stages)
                obj.stages{i}.check(problem);
            end
        end

        function extra = result_extra(obj)
            extra = struct("stages", obj.stage_log);
        end

        function initialize(obj)
            obj.run_max_nfe = obj.evaluator.max_nfe;
            obj.ends = [];
            if ~isempty(obj.shares)
                obj.ends = ypea.internal.round_even(cumsum(obj.shares(:)') * obj.max_nfe);
            end
            obj.stage_log = [];
            obj.k = 0;
            obj.next_stage(obj.x0_codes);
        end

        function iterate(obj)
            st = obj.stage;
            before = obj.nfe;
            st.iter = st.iter + 1;
            st.iterate();
            obj.pop = st.pop;
            if obj.nfe == before && st.stop_request == ""
                st.stop_request = "no_evaluations";
            end
            if obj.stage_done()
                obj.next_stage([]);
            end
        end
    end

    methods (Access = private)
        function e = stage_end_nfe(obj, k, st)
            if k == numel(obj.stages)
                e = obj.run_max_nfe;
                return
            end
            e = [];
            if ~isempty(obj.run_max_nfe)
                e(end + 1) = obj.run_max_nfe;
            end
            if ~isempty(obj.ends)
                e(end + 1) = obj.ends(k);
            end
            if ~isempty(st.max_nfe)
                e(end + 1) = obj.nfe + st.max_nfe;
            end
            if ~isempty(e)
                e = min(e, [], 2);
            end
        end

        function next_stage(obj, x0)
            % end the current stage (if any) and start the next ones until one runs
            while true
                if obj.k >= 1
                    obj.stage_log(end).end_iteration = obj.iter;
                    obj.stage_log(end).end_nfe = obj.nfe;
                    obj.stage_log(end).stop_reason = obj.stage_reason;
                    obj.stage_log(end).extra = obj.stage.result_extra();
                    ev = obj.evaluator;
                    if ev.stop_reason == "max_nfe" && (isempty(obj.run_max_nfe) || obj.nfe < obj.run_max_nfe)
                        ev.set_stop_reason("");  % the stage's share ended, not the run's budget
                    end
                    if obj.k == numel(obj.stages) || ev.stop_reason ~= ""
                        reason = ev.stop_reason;
                        if reason == ""
                            reason = obj.stage_reason;
                        end
                        obj.request_stop(reason);
                        return
                    end
                    x0 = obj.handoff(obj.stage, obj.stages{obj.k + 1});
                end
                obj.k = obj.k + 1;
                st = obj.new_stage(obj.stages{obj.k}, false);
                obj.stage = st;
                e = obj.stage_end_nfe(obj.k, st);
                obj.evaluator.set_max_nfe(e);
                last = obj.k == numel(obj.stages);
                if ~isempty(e) && isempty(st.max_nfe) && (~isempty(obj.ends) || last)
                    st.max_nfe = e - obj.nfe;  % its budget, for schedules that must end with the stage
                end
                entry = struct("stage", obj.k, "algorithm", st.short_name, "start_iteration", obj.iter, ...
                    "start_nfe", obj.nfe, "end_iteration", [], "end_nfe", [], "stop_reason", "", "extra", struct());
                if isempty(obj.stage_log)
                    obj.stage_log = entry;
                else
                    obj.stage_log(end + 1) = entry;
                end
                if isempty(x0) && obj.k == 1
                    st.x0_codes = st.start_codes(obj.problem);
                else
                    st.x0_codes = x0;
                end
                st.initialize();
                obj.pop = st.pop;
                if ~obj.stage_done()
                    return
                end
            end
        end

        function x0 = handoff(obj, done, nxt)
            pop = done.pop;
            if isempty(pop) || length(pop) == 0 %#ok<ISMT>
                x0 = [];
                if ~isempty(obj.best)
                    x0 = obj.best.X;
                end
                return
            end
            if obj.problem.n_obj > 1  % by front, the order of the population within a front
                [~, order] = sort(obj.nondominated_sort(pop));  % stable
            else
                order = obj.argsort(pop);
            end
            if ~nxt.auto_pop_size && ~isempty(nxt.pop_size)
                n = nxt.pop_size;
            else
                n = 1;
            end
            x0 = pop.X(order(1:min(n, length(pop))), :);
        end

        function done = stage_done(obj)
            st = obj.stage;
            last = obj.k == numel(obj.stages);
            reason = "";
            if obj.evaluator.stop_reason ~= ""
                reason = obj.evaluator.stop_reason;
            elseif st.stop_request ~= ""
                reason = st.stop_request;
            elseif ~isempty(st.max_iter) && st.iter >= st.max_iter
                reason = "max_iter";
            elseif ~last && isempty(obj.ends) && ~isempty(st.iter_limit) && st.iter >= st.iter_limit
                reason = "max_iter";  % the default 100 iterations of a stage without limits
            elseif ~isempty(st.max_time) && st.elapsed() >= st.max_time
                reason = "max_time";
            end
            obj.stage_reason = reason;
            done = reason ~= "";
        end
    end
end
