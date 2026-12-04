classdef Clock < handle
    %CLOCK The timer of a run: seconds since it was made.
    %   With replay = true (ask and tell), every reading is logged, and after
    %   rewind() the same readings come back in the same order. So a run that
    %   is replayed makes exactly the same time-based decisions (max_time),
    %   and only readings past the log measure the time again.

    properties (Access = private)
        start
        replay = false
        log = zeros(0, 1)
        pos = 0
    end

    methods
        function obj = Clock(replay)
            obj.start = tic;
            obj.replay = nargin >= 1 && replay;
        end

        function t = read(obj)
            if ~obj.replay
                t = toc(obj.start);
                return
            end
            obj.pos = obj.pos + 1;
            if obj.pos <= numel(obj.log)
                t = obj.log(obj.pos);
            else
                t = toc(obj.start);
                obj.log(end + 1, 1) = t;
            end
        end

        function rewind(obj)
            obj.pos = 0;
        end
    end
end
