classdef AskTell < handle
    %ASKTELL A run whose solutions you evaluate yourself. Create it with Algorithm.ask_tell.
    %
    %   run = ypea.PSO(max_nfe=500).ask_tell(problem, seed=0);
    %   while ~run.done
    %       solutions = run.ask();
    %       f = zeros(numel(solutions), 1);
    %       for i = 1:numel(solutions)
    %           f(i) = my_objective(solutions(i));
    %       end
    %       run.tell(f);
    %   end
    %   result = run.result();
    %
    %   ask() returns the next batch of decoded solutions, a struct array (for
    %   a vectorized problem, one struct whose fields hold the whole batch,
    %   one row per solution). Their codes are in codes. tell takes what the
    %   objective would return, for the whole batch:
    %       run.tell(f), run.tell(f, g) or run.tell(f, g, h)
    %   f has one row per solution (n x n_obj), and so do g (inequality
    %   constraints) and h (equality constraints). Each of them may also be a
    %   cell array with one entry per solution, for example when solutions
    %   return different numbers of constraints. For a vectorized problem the
    %   arguments are exactly what the objective would return for the batch.
    %   The batch size changes from call to call (some algorithms ask for one
    %   solution at a time), and the run never asks for more than max_nfe
    %   evaluations. Told the true values, the run gives exactly the Result
    %   that solve gives with the same seed.
    %
    %   How it works: MATLAB has no threads, so each ask replays the run from
    %   its start with the same seed, answers every batch already told from
    %   memory, and stops at the first batch with no values yet. The
    %   objective is never evaluated twice, but the algorithm's own work is
    %   repeated on every ask, so a run of B batches costs about B times B / 2
    %   batches of algorithm work. Callbacks and display lines run once each,
    %   at the same points as in solve. A callback that changes the algorithm's
    %   settings during the run is not supported (the change is lost on the
    %   next replay). The clock is replayed too, so max_time counts the time
    %   spent evaluating, as in solve.
    %
    %   Properties: done (true when the run has ended, then result() gives its
    %   Result), codes (codes of the batch that ask() returned last, n x
    %   code_size) and algorithm (the copy of the algorithm that runs, to
    %   read iter or pop while the run waits for values).

    properties (SetAccess = private)
        done = false  % true when the run has ended, then result() gives its Result
        codes = []  % codes of the batch that ask() returned last, n x code_size
        algorithm = []  % the copy of the algorithm that runs, to read iter or pop between calls
    end

    properties (Access = private)
        template            % copy of the algorithm, the settings of every replay
        problem
        seed                % the seed given ([] for the clock)
        run_seed            % the seed every replay uses
        callbacks
        keep_evaluations
        cache = {}          % told batches: {X, F, P, count}
        next = 0            % batches answered in the current replay
        stopping = ""       % stop reason given to stop()
        asked = false
        solutions = []
        result_ = []
        error_ = []
        empty = false       % stopped before any evaluation
        clock
        delivered = 0       % callback events already run
    end

    methods
        function obj = AskTell(algorithm, problem, seed, callbacks, keep_evaluations)
            obj.template = copy(algorithm);
            obj.problem = problem;
            obj.seed = seed;
            obj.run_seed = seed;
            if isempty(seed)  % a replay must repeat the run, so draw the seed once
                s = RandStream("mt19937ar", "Seed", "shuffle");
                obj.run_seed = randi(s, 2^32) - 1;
            end
            obj.callbacks = callbacks;
            obj.keep_evaluations = keep_evaluations;
            obj.clock = ypea.internal.Clock(true);
            obj.replay();
        end

        function sols = ask(obj)
            %ASK The next batch of decoded solutions to evaluate (their codes are in codes).
            if obj.done
                error("ypea:asktell", "The run is done: call result().");
            end
            if obj.asked
                error("ypea:asktell", "tell() the values of the last batch before asking again.");
            end
            obj.asked = true;
            sols = obj.solutions;
        end

        function tell(obj, varargin)
            %TELL Give the values of the batch that ask() returned, in the same order.
            %   run.tell(f), run.tell(f, g) or run.tell(f, g, h). The run then continues
            %   until it asks for the next batch or ends. An error of the algorithm or
            %   of a callback is raised here.
            if obj.done
                error("ypea:asktell", "The run is done: call result().");
            end
            if ~obj.asked
                error("ypea:asktell", "Call ask() before tell().");
            end
            count = numel(varargin);
            if count < 1 || count > 3
                error("ypea:objective", "tell takes f, (f, g) or (f, g, h).");
            end
            % parsed here, so wrong values raise now and the run can go on
            n = size(obj.codes, 1);
            p = obj.problem;
            if p.vectorized
                for k = 1:count
                    ypea.AskTell.check_numbers(varargin{k});
                end
                outs = varargin;
            else
                outs = cell(n, 1);
                for i = 1:n
                    outs{i} = cell(1, count);
                    for k = 1:count
                        outs{i}{k} = ypea.AskTell.entry(varargin{k}, i, n);
                    end
                end
            end
            [F, P] = p.parse_outputs(outs, count, n);
            obj.asked = false;
            obj.cache{end + 1} = {obj.codes, F, P, count};
            obj.replay();
        end

        function result = stop(obj, reason)
            %STOP End the run now and return its Result, with reason (default "stopped")
            %   as the stop reason.
            if nargin < 2
                reason = "stopped";
            end
            if ~obj.done
                obj.asked = false;
                obj.stopping = string(reason);
                obj.replay();
            end
            result = obj.result();
        end

        function r = result(obj)
            %RESULT The ypea.Result of the run, once it is done.
            if ~obj.done
                error("ypea:asktell", "The run is not done: keep asking and telling, or call stop().");
            end
            if ~isempty(obj.error_)
                error("ypea:asktell", "The run failed: %s", obj.error_.message);
            end
            if obj.empty
                error("ypea:asktell", "The run was stopped before any solution was evaluated, so it has no result.");
            end
            r = obj.result_;
        end
    end

    methods (Hidden)
        function [F, P, count] = answer(obj, X)
            %ANSWER Called by the evaluator: the told values of the next batch, or the end of this replay.
            obj.next = obj.next + 1;
            if obj.next <= numel(obj.cache)
                b = obj.cache{obj.next};
                if ~isequaln(b{1}, X)
                    error("ypea:asktell", "The run did not repeat itself, so ask and tell cannot replay it. " + ...
                        "Does the algorithm or a callback use a random source other than alg.rng?");
                end
                [F, P, count] = b{2:4};
                return
            end
            if obj.stopping ~= ""
                throw(MException("ypea:stoprun", "%s", obj.stopping));
            end
            obj.codes = X;
            error("ypea:asktell:pending", "A batch waits for its values (internal to ask and tell).");
        end
    end

    methods (Access = private)
        function replay(obj)
            % run from the start until the first batch without values, or to the end
            alg = copy(obj.template);
            obj.algorithm = alg;
            obj.next = 0;
            obj.clock.rewind();
            ev = alg.new_evaluator(obj.problem, obj.keep_evaluations);
            ev.source = obj;
            try
                r = alg.run(obj.problem, obj.run_seed, obj.callbacks, ev, obj.clock, obj.delivered);
            catch e
                obj.delivered = max(obj.delivered, alg.event_count);
                if e.identifier == "ypea:asktell:pending"
                    obj.solutions = obj.problem.decode(obj.codes);
                    return
                end
                obj.done = true;
                obj.codes = [];
                obj.solutions = [];
                if e.identifier == "ypea:stoprun"
                    obj.empty = true;
                    return
                end
                obj.error_ = e;
                rethrow(e);
            end
            r.seed = obj.seed;
            obj.result_ = r;
            obj.done = true;
            obj.codes = [];
            obj.solutions = [];
        end
    end

    methods (Static, Access = private)
        function v = entry(A, i, n)
            % the value of solution i: entry i of a cell, or row i of a numeric array
            if iscell(A)
                if numel(A) ~= n
                    error("ypea:objective", "Expected %d values (one per solution), got %d.", n, numel(A));
                end
                v = A{i};
                ypea.AskTell.check_numbers(v);
                return
            end
            ypea.AskTell.check_numbers(A);
            if size(A, 1) ~= n && isvector(A) && numel(A) == n
                A = A(:);
            end
            if size(A, 1) ~= n
                error("ypea:objective", "Expected %d values (one row per solution), got %d rows.", n, size(A, 1));
            end
            v = A(i, :);
        end

        function check_numbers(A)
            if ~(isnumeric(A) || islogical(A))
                error("ypea:objective", "Objective and constraint values must be numbers, got %s.", class(A));
            end
        end
    end
end
