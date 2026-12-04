classdef Callback < handle
    %CALLBACK Base class of callback objects for Algorithm.solve.
    %   Override any of on_start(alg), on_iteration(alg) and
    %   on_end(alg, result). on_iteration is called after every iteration,
    %   and returning true stops the run.

    methods
        function on_start(obj, alg) %#ok<INUSD>
        end

        function stop = on_iteration(obj, alg) %#ok<INUSD>
            stop = false;
        end

        function on_end(obj, alg, result) %#ok<INUSD>
        end
    end
end
