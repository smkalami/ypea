classdef MaxMinAntSystem < ypea.internal.AntColony
    %MAXMINANTSYSTEM MAX-MIN Ant System (MMAS).
    %   Only one solution deposits after each colony: the iteration best, or
    %   the best so far as schedule says. Trails stay within [tau_min,
    %   tau_max], where tau_max = 1 / (rho f_best) and tau_min = tau_max (1 -
    %   p^(1/n)) / ((avg - 1) p^(1/n)), with p = p_best, n the number of
    %   choices per ant and avg the mean number of options per choice. Trails
    %   start at 1 / (rho f_nn) and are reset to tau_max after restart_after
    %   iterations without a better solution. The number of resets is in
    %   result.extra.restarts. ypea.MMAS is a short name.
    %
    %   Settings
    %   beta           Heuristic weight (default 2).
    %   rho            Evaporation rate (default 0.02).
    %   p_best         Probability that a converged colony builds the best
    %                  solution (default 0.05).
    %   schedule       "iteration" (default), "best", or "mixed" (iteration best
    %                  for the first 25 iterations, then the best so far every 5,
    %                  3 and 2 iterations up to 75, 125 and 250, and every
    %                  iteration after that, Eq. 3.20 of the book).
    %   restart_after  Iterations without improvement before the trails are
    %                  reset (default 250), or empty.
    %   alpha (default 1), heuristic, pheromone, tour, order, tau0 and pop_size
    %   (default: the number of choices per ant), see ypea.internal.AntColony,
    %   and the common settings of ypea.Algorithm.
    %
    %   References: T. Stutzle and H. H. Hoos, "MAX-MIN Ant System", Future
    %   Generation Computer Systems 16(8), 2000, 889 to 914. M. Dorigo and T.
    %   Stutzle, "Ant Colony Optimization", MIT Press, 2004, Chapter 3.

    properties (Constant)
        name = "MAX-MIN Ant System"
        short_name = "MMAS"
    end

    properties
        p_best = 0.05
        schedule = "iteration"
        restart_after = 250
    end

    properties (SetAccess = protected, Transient)
        restarts = 0
    end

    properties (Access = protected, Transient)
        stall = 0
    end

    methods
        function obj = MaxMinAntSystem(varargin)
            obj@ypea.internal.AntColony(varargin{:});
        end

        function validate(obj)
            validate@ypea.internal.AntColony(obj);
            check = @ypea.internal.check;
            check(ypea.internal.is_real(obj.p_best, 0, 1) && obj.p_best > 0 && obj.p_best < 1, ...
                "p_best must be in (0, 1).");
            check(any(string(obj.schedule) == ["iteration", "best", "mixed"]), ...
                "schedule must be ""iteration"", ""best"" or ""mixed"".");
            check(isempty(obj.restart_after) || ypea.internal.is_int(obj.restart_after, 1), ...
                "restart_after must be empty or a positive integer.");
        end

        function [lo, hi] = limits(obj)
            %LIMITS The trail limits [tau_min, tau_max] of the current run.
            hi = obj.best_quality() / obj.rho;
            n = obj.cons.steps;
            avg = obj.cons.choices;
            pn = obj.p_best ^ (1 / n);
            if avg > 1
                lo = hi * (1 - pn) / ((avg - 1) * pn);
            else
                lo = hi;
            end
            lo = min(lo, hi);
        end
    end

    methods (Access = protected)
        function init_defaults(obj)
            init_defaults@ypea.internal.AntColony(obj);
            obj.rho = 0.02;
        end

        function t = start_trail(obj, q)
            t = q / obj.rho;
        end

        function initialize(obj)
            initialize@ypea.internal.AntColony(obj);
            obj.restarts = 0;
            obj.stall = 0;
        end

        function extra = result_extra(obj)
            extra = struct("restarts", obj.restarts);
        end

        function tf = use_best(obj)
            if obj.schedule ~= "mixed"
                tf = obj.schedule == "best";
                return
            end
            i = obj.iter;
            if i <= 25
                every = 0;
            elseif i <= 75
                every = 5;
            elseif i <= 125
                every = 3;
            elseif i <= 250
                every = 2;
            else
                every = 1;
            end
            tf = every > 0 && mod(i, every) == 0;
        end

        function iterate(obj)
            before = obj.best;  % the evaluation below updates the best
            pop = obj.colony();
            q = obj.quality(pop);
            obj.evaporate();
            if obj.use_best()
                obj.deposit(obj.best, obj.best_quality());
            else
                i = obj.argbest(pop);
                obj.deposit(pop.rows(i), q(i));
            end
            [lo, hi] = obj.limits();
            for k = 1:numel(obj.tau)
                obj.tau{k} = min(max(obj.tau{k}, lo), hi);
            end
            if obj.better(obj.best, before)
                obj.stall = 0;
            else
                obj.stall = obj.stall + 1;
            end
            if ~isempty(obj.restart_after) && obj.stall >= obj.restart_after
                for k = 1:numel(obj.tau)
                    obj.tau{k}(:) = hi;
                end
                obj.restarts = obj.restarts + 1;
                obj.stall = 0;
            end
            obj.pop = pop;
        end
    end
end
