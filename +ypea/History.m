classdef History
    %HISTORY Per iteration records, plus the exact trace of improvements.
    %   iteration, nfe, best_obj_value, best_violation and time have one
    %   entry per iteration (iteration 0 is the initialization). trace_nfe,
    %   trace_obj_value and trace_violation have one entry per improvement
    %   of the best. trace_feasible_nfe and trace_feasible_obj_value have
    %   one entry per improvement of the best feasible solution.
    %
    %   With several objectives, best_obj_value is NaN, best_violation is the
    %   smallest violation in the front, and archive_size gives the size of
    %   the front, all per iteration. The trace then logs the front exactly:
    %   one entry per solution that entered it, with trace_obj_value of size
    %   entries x n_obj, and trace_removed_nfe the NFE at which that solution
    %   left the front (-1 if it is still there). front_at(nfe) rebuilds the
    %   front at any number of evaluations, for example to compute an indicator.

    properties
        iteration  % iteration number, one per iteration (0 is the initialization)
        nfe  % evaluations used at the end of each iteration
        best_obj_value  % best objective value at each iteration (NaN with several objectives)
        best_violation  % violation of the best at each iteration (several objectives: the smallest in the front)
        time  % seconds since the start, at each iteration
        trace_nfe  % evaluation number of each improvement (several objectives: of each front entry)
        trace_obj_value  % objective value of each improvement (several objectives: entries x n_obj)
        trace_violation  % violation of each improvement
        trace_feasible_nfe  % evaluation number of each improvement of the best feasible solution
        trace_feasible_obj_value  % objective value of each improvement of the best feasible solution
        archive_size  % several objectives: size of the front at each iteration
        trace_removed_nfe  % several objectives: NFE at which each trace entry left the front, or -1
    end

    methods
        function obj = History(iteration, nfe, best_obj_value, best_violation, time, ...
                trace_nfe, trace_obj_value, trace_violation)
            if nargin == 0
                return
            end
            obj.iteration = iteration;
            obj.nfe = nfe;
            obj.best_obj_value = best_obj_value;
            obj.best_violation = best_violation;
            obj.time = time;
            obj.trace_nfe = trace_nfe;
            obj.trace_obj_value = trace_obj_value;
            obj.trace_violation = trace_violation;
        end

        function out = at_nfe(obj, points)
            %AT_NFE Best objective value found within each number of evaluations in points.
            %   A number for a single point, an array of the same size for
            %   several. NaN before the first evaluation. One objective only.
            if ~isempty(obj.archive_size)  % several objectives (archive_size is set only then)
                error("ypea:history", "A multi-objective run has no best value: use front_at(nfe).");
            end
            out = nan(size(points));
            for k = 1:numel(points)
                j = find(obj.trace_nfe <= points(k), 1, "last");
                if ~isempty(j)
                    out(k) = obj.trace_obj_value(j);
                end
            end
        end

        function F = front_at(obj, nfe)
            %FRONT_AT Several objectives: the objective values of the front after nfe
            %   evaluations, one row per solution.
            F = obj.trace_obj_value(obj.front_mask(nfe), :);
        end

        function mask = front_mask(obj, nfe)
            %FRONT_MASK Several objectives: a logical column marking the trace entries
            %   that formed the front after nfe evaluations, for example
            %   trace_violation(mask).
            if isempty(obj.archive_size)
                error("ypea:history", "front_at needs a multi-objective run.");
            end
            gone = obj.trace_removed_nfe;
            mask = (obj.trace_nfe <= nfe) & ((gone < 0) | (gone > nfe));
        end
    end
end
