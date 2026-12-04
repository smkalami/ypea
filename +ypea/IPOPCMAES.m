classdef IPOPCMAES < ypea.internal.CMAESCore
    %IPOPCMAES CMA-ES that restarts with a larger population when it stops making progress.
    %   Each run is the ypea.CMAES of this toolbox. When a restart criterion
    %   holds, a new run starts from a random mean with step size sigma0,
    %   and the population size is multiplied by pop_size_factor. The number
    %   of parents is always floor(lambda / 2). The best solution over all
    %   runs is the result. Each restart evaluates its initial mean once.
    %   Bounds are handled by reflection, as in ypea.CMAES (the paper used a
    %   penalty).
    %
    %   Settings
    %   pop_size         Population size (lambda) of the first run. Empty (the
    %                    default) gives the CMA-ES default 4 + floor(3 ln n),
    %                    where n is the number of codes.
    %   sigma0           Initial step size of every run, in code units (the
    %                    search space is [0, 1] per code). Default 0.5, half
    %                    the width of the search space.
    %   x0               One starting solution (any form x0 accepts), used as
    %                    the initial mean of the first run. Empty (the default)
    %                    draws it at random. Later runs always start from a
    %                    random mean.
    %   pop_size_factor  Factor that multiplies lambda at each restart.
    %                    Default 2. pycma calls it incpopsize.
    %   max_restarts     Maximum number of restarts. Empty (the default) means
    %                    no limit. When the limit is reached and a restart
    %                    criterion holds, the run stops with the reason
    %                    "max_restarts".
    %   tol_fun          Restart when the range of the best values of the last
    %                    10 + ceil(30 n / lambda) iterations and all values of
    %                    the current iteration is below this. Default 1e-12.
    %                    Use 0 to turn it off (it stops a run that has already
    %                    converged to an exact optimum).
    %   tol_hist_fun     Restart when 10 + ceil(30 n / lambda) iterations have
    %                    passed and the range of their best values is below
    %                    this. Equal values, also infinite ones, have range 0.
    %                    Default 1e-12. Use 0 to turn it off.
    %   tol_x            Restart when sigma times max(sqrt(C_ii), |pc_i|) is
    %                    below this for every coordinate i. Empty (the default)
    %                    gives 1e-12 * sigma0.
    %   max_condition    Restart when the condition number of C exceeds this.
    %                    Default 1e14.
    %   and the common settings of ypea.Algorithm. The CMA-ES setting mu is
    %   not used: it is always floor(lambda / 2).
    %
    %   The paper's NoEffectAxis and NoEffectCoord criteria are always on.
    %   The criteria on objective values use only iterations whose samples
    %   are all feasible.
    %
    %   After a run, restarts is the number of restarts, lam_current the
    %   population size of the last run, and restart_log a struct array with
    %   fields nfe, lam (the new lambda) and reason for each restart.
    %
    %   References: A. Auger and N. Hansen, "A restart CMA evolution strategy
    %   with increasing population size", IEEE Congress on Evolutionary
    %   Computation (CEC 2005), pp. 1769 to 1776. N. Hansen, "The CMA
    %   Evolution Strategy: A Tutorial", arXiv:1604.00772 (2016).

    properties (Constant)
        name = "CMA-ES with Restarts and Increasing Population Size"
        short_name = "IPOP-CMA-ES"
    end

    properties
        pop_size_factor = 2
        max_restarts = []
        tol_fun = 1e-12
        tol_hist_fun = 1e-12
        tol_x = []
        max_condition = 1e14
    end

    properties (SetAccess = protected, Transient)
        lam_current = []
        restarts = 0
        restart_log = struct("nfe", {}, "lam", {}, "reason", {})
        gen = 0           % iterations of the current run
        best_hist = []    % best value of each iteration of the current run (row)
    end

    methods
        function obj = IPOPCMAES(varargin)
            % mu is always floor(lambda / 2) here
            args = ypea.IPOPCMAES.without_mu(varargin);
            obj@ypea.internal.CMAESCore(args{:});
        end

        function p = params(obj)
            p = params@ypea.internal.CMAESCore(obj);
            p = rmfield(p, "mu");
        end

        function validate(obj)
            validate@ypea.internal.CMAESCore(obj);
            check = @ypea.internal.check;
            check(ypea.internal.is_real(obj.pop_size_factor) && obj.pop_size_factor > 1, ...
                "pop_size_factor must be greater than 1");
            check(isempty(obj.max_restarts) || ypea.internal.is_int(obj.max_restarts, 0), ...
                "max_restarts must be a nonnegative integer or empty");
            check(ypea.internal.is_real(obj.tol_fun, 0), "tol_fun must be a nonnegative number");
            check(ypea.internal.is_real(obj.tol_hist_fun, 0), "tol_hist_fun must be a nonnegative number");
            check(isempty(obj.tol_x) || ypea.internal.is_real(obj.tol_x, 0), "tol_x must be a nonnegative number or empty");
            check(ypea.internal.is_real(obj.max_condition) && obj.max_condition > 1, ...
                "max_condition must be greater than 1");
        end

        function reason = stop_criterion(obj)
            %STOP_CRITERION Name of the restart criterion that holds for the current run, or "".
            reason = "";
            if obj.gen == 0
                return
            end
            n = obj.dim;
            s = obj.sigma;
            L = 10 + ceil(30 * n / obj.lam_current);
            hist = obj.best_hist(max(end - L + 1, 1):end);
            % both need a full history, so a flat objective cannot double lambda every iteration
            if numel(hist) >= L && all(obj.pop.V <= 0)
                if ypea.IPOPCMAES.span([hist, obj.min_keys(obj.pop)']) < obj.tol_fun
                    reason = "tol_fun";
                    return
                end
            end
            if numel(hist) >= L && ypea.IPOPCMAES.span(hist) < obj.tol_hist_fun
                reason = "tol_hist_fun";
                return
            end
            tol = obj.tol_x;
            if isempty(tol)
                tol = 1e-12 * obj.sigma0;
            end
            if all(s * max(sqrt(diag(obj.C))', abs(obj.pc)) < tol)
                reason = "tol_x";
                return
            end
            i = mod(obj.gen, n) + 1;
            if all(obj.mean == obj.mean + 0.1 * s * obj.D(i) * obj.B(:, i)')
                reason = "no_effect_axis";
                return
            end
            if any(obj.mean == obj.mean + 0.2 * s * sqrt(diag(obj.C))')
                reason = "no_effect_coord";
                return
            end
            if (max(obj.D, [], 2) / min(obj.D, [], 2))^2 > obj.max_condition
                reason = "condition_cov";
            end
        end
    end

    methods (Static)
        function lam = next_lambda(lam, factor)
            %NEXT_LAMBDA Population size after a restart: grows by at least one (halves round to even, as in Python).
            lam = max(lam + 1, ypea.internal.round_even(lam * factor));
        end

        function s = span(values)
            %SPAN Range of the values. Equal values (including a plateau of Inf) have range 0.
            if all(values == values(1))
                s = 0;
                return
            end
            s = max(values) - min(values);
            if ~isfinite(s)
                s = Inf;
            end
        end
    end

    methods (Static, Access = private)
        function args = without_mu(args)
            [args, ~] = ypea.operators.PermutationOperators.take(args, "mu");
        end
    end

    methods (Access = protected)
        function init_defaults(obj)
            init_defaults@ypea.internal.CMAESCore(obj);
            obj.sigma0 = 0.5;
        end

        function v = current_lambda(obj)
            v = obj.lam_current;
        end

        function m = parents(~, lam)
            m = floor(lam / 2);
        end

        function initialize(obj)
            obj.lam_current = obj.default_lambda();
            obj.restarts = 0;
            obj.restart_log = struct("nfe", {}, "lam", {}, "reason", {});
            obj.start_run();
        end

        function start_run(obj)
            obj.start_cmaes();
            obj.gen = 0;
            obj.best_hist = [];
        end

        function restart(obj, reason)
            obj.restarts = obj.restarts + 1;
            obj.lam_current = ypea.IPOPCMAES.next_lambda(obj.lam_current, obj.pop_size_factor);
            obj.restart_log(end + 1) = struct("nfe", obj.nfe, "lam", obj.lam_current, "reason", reason);
            obj.x0_codes = [];  % only the first run starts at x0
            obj.start_run();
        end

        function extra = result_extra(obj)
            extra = struct("restarts", obj.restarts, "restart_log", obj.restart_log);
        end

        function iterate(obj)
            reason = obj.stop_criterion();
            if reason ~= ""
                if ~isempty(obj.max_restarts) && obj.restarts >= obj.max_restarts
                    obj.request_stop("max_restarts");
                    return
                end
                obj.restart(reason);
            end
            obj.gen = obj.gen + 1;
            it = obj.iter;
            obj.iter = obj.gen;  % CMAES uses iter as the run's iteration count
            try
                iterate@ypea.internal.CMAESCore(obj);
            catch e
                obj.iter = it;
                rethrow(e);
            end
            obj.iter = it;
            if all(obj.pop.V <= 0)
                obj.best_hist(end + 1) = min(obj.min_keys(obj.pop), [], 1);
            else
                obj.best_hist = [];
            end
        end
    end
end
