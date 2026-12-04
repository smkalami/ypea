classdef Print < ypea.callbacks.Callback
    %PRINT Print progress every few iterations.
    %   ypea.callbacks.Print(every=1)
    %
    %   Example:
    %       result = alg.solve(problem, callbacks={ypea.callbacks.Print(every=10)});

    properties
        every = 1  % print every this many iterations
    end

    methods
        function obj = Print(varargin)
            o = ypea.internal.parse_args(varargin, "every", struct("every", 1), "ypea.callbacks.Print");
            obj.every = o.every;
        end

        function on_start(~, alg)
            fprintf("%s started on %s\n", alg.full_name, alg.problem.name);
        end

        function stop = on_iteration(obj, alg)
            stop = false;
            if mod(alg.iter, obj.every) ~= 0
                return
            end
            b = alg.best;
            if isempty(b)  % several objectives
                fprintf("Iteration %d: Front size = %d, NFE = %d\n", alg.iter, length(alg.front), alg.nfe);
            elseif b.V(1) <= 0
                fprintf("Iteration %d: Best Obj. Value = %.6g, NFE = %d\n", alg.iter, b.F(1, 1), alg.nfe);
            else
                fprintf("Iteration %d: Best Obj. Value = %.6g, violation = %.3g, NFE = %d\n", ...
                    alg.iter, b.F(1, 1), b.V(1), alg.nfe);
            end
        end

        function on_end(~, ~, result)
            if isempty(result.best)
                fprintf("Finished: %s, front size = %d\n", result.stop_reason, length(result.front));
                return
            end
            fprintf("Finished: %s, best = %.6g\n", result.stop_reason, result.best.obj_value);
        end
    end
end
