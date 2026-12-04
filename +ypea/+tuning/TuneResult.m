classdef TuneResult
    %TUNERESULT The outcome of ypea.tuning.tune.
    %
    %   best             the best setting found (tuned parameters only), a struct
    %   elites           the surviving settings of the last race, best first (struct array)
    %   history          one entry per iteration (new and total settings, instances, runs
    %                    used, survivors, elites and their mean ranks), a struct array
    %   runs             runs used in total, at most the budget. A race step runs every
    %                    remaining setting on one more instance, so a few runs too few for
    %                    a whole step stay unused.
    %   budget           the budget given to tune
    %   fixed            the settings that were not tuned
    %   max_nfe_per_run  the evaluation budget of each tuning run
    %
    %   res.algorithm(max_nfe=50000) builds the tuned algorithm with your own budget.

    properties (SetAccess = private)
        algorithm_class   % function handle, for example @ypea.DE
        best  % the best setting found (tuned parameters only), a struct
        elites  % the surviving settings of the last race, best first (struct array)
        history  % one entry per iteration, a struct array (see the class help)
        runs  % runs used in total, at most the budget
        fixed  % the settings that were not tuned
        max_nfe_per_run  % the evaluation budget of each tuning run
        budget  % the budget given to tune
    end

    methods
        function obj = TuneResult(algorithm_class, best, elites, history, runs, fixed, max_nfe_per_run, budget)
            obj.algorithm_class = algorithm_class;
            obj.best = best;
            obj.elites = elites;
            obj.history = history;
            obj.runs = runs;
            obj.fixed = fixed;
            obj.max_nfe_per_run = max_nfe_per_run;
            obj.budget = budget;
        end

        function text = summary(obj)
            %SUMMARY The best setting and the runs used, as readable text.
            lines = [
                "Tuning " + func2str(obj.algorithm_class)
                "  best setting: " + jsonencode(obj.best)
                ];
            if isempty(obj.budget)
                lines(end + 1) = sprintf("  runs used: %d", obj.runs);
            else
                lines(end + 1) = sprintf("  runs used: %d of %d", obj.runs, obj.budget);
                if obj.runs < obj.budget
                    lines(end + 1) = "  (the rest is too few for one more race step, which runs every " + ...
                        "remaining setting once)";
                end
            end
            text = strjoin(lines, newline);
        end

        function alg = algorithm(obj, varargin)
            %ALGORITHM The tuned algorithm: the fixed settings, then the best ones, then
            %   the name, value pairs given here, for example res.algorithm(max_nfe=50000).
            args = {};
            sources = {obj.fixed, obj.best};
            for s = 1:numel(sources)
                names = fieldnames(sources{s});
                for k = 1:numel(names)
                    args = [args, {names{k}, sources{s}.(names{k})}]; %#ok<AGROW>
                end
            end
            alg = obj.algorithm_class(args{:}, varargin{:});
        end

        function d = to_dict(obj)
            %TO_DICT Plain data, as written to tune.json.
            d = ypea.internal.plain(struct("algorithm", func2str(obj.algorithm_class), "best", obj.best, ...
                "elites", obj.elites, "history", obj.history, "runs", obj.runs, "fixed", obj.fixed, ...
                "max_nfe_per_run", obj.max_nfe_per_run, "budget", obj.budget));
        end
    end
end
