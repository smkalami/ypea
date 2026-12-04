classdef Result
    %RESULT What Algorithm.solve returns.
    %   best is the best solution by the problem's comparison rules (with
    %   constraints="penalty" it may be infeasible). best_feasible is the
    %   best feasible solution by objective value alone, or empty when no
    %   feasible solution was found. With the default feasibility rules it
    %   equals best once a feasible solution exists.
    %
    %   With several objectives, best and best_feasible are empty, and front
    %   holds the non-dominated solutions (a ypea.Front).
    %
    %   evaluations holds every evaluated solution when the run was started
    %   with keep_evaluations=true. constraint_scale holds the scale of each
    %   constraint (the inequalities, then the equalities) when the problem
    %   scales its constraints. Every violation in the result is the sum of
    %   the violations divided by these scales.

    properties
        best             % ypea.Individual, or [] with several objectives
        history          % ypea.History
        algorithm        % short name of the algorithm
        params           % struct of the algorithm settings
        problem          % name of the problem
        seed             % the seed of the run ([] when none was given)
        nfe              % number of objective evaluations
        iterations       % number of iterations
        run_time         % seconds
        stop_reason      % "max_iter", "max_nfe", "max_time", "target", "callback", ...
        optimum = []     % known optimal value of the problem, or []
        extra = struct() % algorithm specific information
        front = []       % ypea.Front: the non-dominated solutions (several objectives), or []
        best_feasible = []  % ypea.Individual, or []
        evaluations = [] % ypea.Evaluations, or []
        constraint_scale = []  % scale of each constraint, or []
    end

    properties (Dependent)
        error  % distance of the best objective value from the known optimum, or []
    end

    methods
        function e = get.error(obj)
            if isempty(obj.optimum) || isempty(obj.best)
                e = [];
            else
                e = abs(obj.best.obj_value - obj.optimum);
            end
        end

        function d = to_dict(obj)
            %TO_DICT Plain data, ready for jsonencode: settings, seed, best solution (or the
            %   front), history and trace, and the evaluations when they were kept. The
            %   same fields as Python's Result.to_dict. Non-finite numbers become the text
            %   "inf", "-inf" or "nan".
            h = obj.history;
            d = struct();
            d.algorithm = obj.algorithm;
            d.problem = obj.problem;
            d.params = obj.params;
            d.seed = obj.seed;
            d.nfe = obj.nfe;
            d.iterations = obj.iterations;
            d.run_time = obj.run_time;
            d.stop_reason = obj.stop_reason;
            d.optimum = obj.optimum;
            d.error = obj.error;
            d.best = individual(obj.best);
            d.history = struct("iteration", h.iteration, "nfe", h.nfe, "best_obj_value", h.best_obj_value, ...
                "best_violation", h.best_violation, "time", h.time);
            d.trace = struct("nfe", h.trace_nfe, "obj_value", h.trace_obj_value, "violation", h.trace_violation);
            d.extra = obj.extra;
            d.constraint_scale = obj.constraint_scale;
            if isempty(obj.front)
                d.best_feasible = individual(obj.best_feasible);
                d.feasible_trace = struct("nfe", h.trace_feasible_nfe, "obj_value", h.trace_feasible_obj_value);
            else
                f = obj.front;
                d.front = struct("obj_values", f.obj_values, "violations", f.violations, ...
                    "positions", f.positions, "solutions", {num2cell(f.solutions(:)')});
                d.history.archive_size = h.archive_size;
                d.trace.removed_nfe = h.trace_removed_nfe;
            end
            if ~isempty(obj.evaluations)
                d.evaluations = obj.evaluations.to_dict();
            end
            d = ypea.internal.plain(d);
        end

        function text = summary(obj)
            %SUMMARY A short text summary: the best value (or the front), the budget used and the stop reason.
            if ~isempty(obj.front)
                f = obj.front;
                lo = min(f.obj_values, [], 1);
                hi = max(f.obj_values, [], 1);
                ranges = strjoin(arrayfun(@(a, b) sprintf("[%.6g, %.6g]", a, b), lo, hi), ", ");
                text = strjoin([
                    sprintf("%s on %s", obj.algorithm, obj.problem)
                    sprintf("  front: %d solutions, %d feasible", length(f), sum(f.feasible))
                    "  objective ranges: " + ranges
                    sprintf("  evaluations: %d, iterations: %d, time: %.3g s, stopped by: %s", ...
                        obj.nfe, obj.iterations, obj.run_time, obj.stop_reason)
                    ], newline);
                return
            end
            lines = [
                sprintf("%s on %s", obj.algorithm, obj.problem)
                sprintf("  best objective value: %.6g", obj.best.obj_value)
                sprintf("  feasible: %s (violation %.3g)", string(obj.best.feasible), obj.best.violation)
                sprintf("  evaluations: %d, iterations: %d, time: %.3g s, stopped by: %s", ...
                    obj.nfe, obj.iterations, obj.run_time, obj.stop_reason)
                ];
            if ~isempty(obj.optimum)
                lines = [lines(1:2); sprintf("  error: %.6g", obj.error); lines(3:end)];
            end
            if ~obj.best.feasible
                if isempty(obj.best_feasible)
                    extra_line = "  best feasible: none found";
                else
                    extra_line = sprintf("  best feasible objective value: %.6g", obj.best_feasible.obj_value);
                end
                lines = [lines(1:end - 1); extra_line; lines(end)];
            end
            text = strjoin(lines, newline);
        end
    end
end

function d = individual(ind)
% an Individual as plain data, or [] (null in JSON)
if isempty(ind)
    d = [];
    return
end
d = struct("obj_value", ind.obj_value, "violation", ind.violation, "feasible", ind.feasible, ...
    "position", ind.position, "solution", ind.solution);
end
