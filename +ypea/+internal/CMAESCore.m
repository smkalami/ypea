classdef (Abstract) CMAESCore < ypea.Algorithm
    %CMAESCORE The CMA-ES machinery shared by ypea.CMAES and ypea.IPOPCMAES.
    %   MATLAB cannot redefine the name constants in a subclass of a finished
    %   algorithm, so both algorithms derive from this abstract class.

    properties
        mu = []
        sigma0 = 0.3
    end

    properties (Dependent)
        lam  % population size in effect (lambda)
    end

    properties (SetAccess = protected, Transient)
        weights = []
        mu_eff = []
        cc = []
        cs = []
        c1 = []
        cmu = []
        damps = []
        chi_n = []
        mean = []    % row
        sigma = []
        C = []
        B = []
        D = []       % row
        pc = []      % row
        ps = []      % row
    end

    methods
        function obj = CMAESCore(varargin)
            obj@ypea.Algorithm(varargin{:});
        end

        function v = get.lam(obj)
            v = obj.current_lambda();
        end

        function validate(obj)
            validate@ypea.Algorithm(obj);
            check = @ypea.internal.check;
            check(isempty(obj.mu) || ypea.internal.is_int(obj.mu, 1), "mu must be a positive integer or empty");
            check(isempty(obj.pop_size) || obj.pop_size >= 2, "pop_size must be at least 2");
            check(isempty(obj.mu) || isempty(obj.pop_size) || obj.mu <= obj.pop_size, "mu must not exceed pop_size");
            check(ypea.internal.is_real(obj.sigma0, 0) && obj.sigma0 > 0, "sigma0 must be positive");
        end
    end

    methods (Static)
        function p = strategy_parameters(n, lam, mu)
            %STRATEGY_PARAMETERS Weights and learning rates for n codes, lambda samples and mu parents.
            %   A struct with weights (row), mu_eff, cc, cs, c1, cmu, damps and chi_n.
            % eq. (49): ln((lambda + 1) / 2) - ln i, or ln(mu + 1/2) for another user given mu
            if mu == floor(lam / 2)
                top = log((lam + 1) / 2);
            else
                top = log(mu + 0.5);
            end
            w = top - log(1:mu);
            p.weights = w / sum(w, 2);
            me = 1 / sum(p.weights .^ 2, 2);
            p.mu_eff = me;
            p.cc = (4 + me / n) / (n + 4 + 2 * me / n);
            p.cs = (me + 2) / (n + me + 5);
            p.c1 = 2 / ((n + 1.3)^2 + me);
            p.cmu = min(1 - p.c1, 2 * (0.25 + me + 1 / me - 2) / ((n + 2)^2 + me));  % eq. (58)
            p.damps = 1 + 2 * max(0, sqrt((me - 1) / (n + 1)) - 1) + p.cs;
            p.chi_n = sqrt(n) * (1 - 1 / (4 * n) + 1 / (21 * n^2));
        end

        function Y = reflect(X)
            %REFLECT Fold points back into [0, 1] by mirroring at the bounds (period 2).
            Y = mod(X, 2);
            Y(Y > 1) = 2 - Y(Y > 1);
        end
    end

    methods (Access = protected)
        function init_defaults(obj)
            obj.pop_size = [];
            obj.auto_pop_size = true;
        end

        function v = current_lambda(obj)
            v = obj.default_lambda();
        end

        function v = default_lambda(obj)
            %DEFAULT_LAMBDA pop_size, or 4 + floor(3 ln d) when it is empty.
            if isempty(obj.pop_size)
                v = 4 + floor(3 * log(obj.dim));
            else
                v = obj.pop_size;
            end
        end

        function m = parents(obj, lam)
            %PARENTS Number of parents for lambda samples.
            if isempty(obj.mu)
                m = floor(lam / 2);
            else
                m = obj.mu;
            end
        end

        function initialize(obj)
            obj.start_cmaes();
        end

        function start_cmaes(obj)
            %START_CMAES Set the strategy parameters and the first mean (a subclass restarts with it).
            n = obj.dim;
            lam_ = obj.lam;
            mu_ = obj.parents(lam_);
            ypea.internal.check(mu_ <= lam_, "mu must not exceed the population size");
            p = ypea.internal.CMAESCore.strategy_parameters(n, lam_, mu_);
            obj.weights = p.weights;
            obj.mu_eff = p.mu_eff;
            obj.cc = p.cc;
            obj.cs = p.cs;
            obj.c1 = p.c1;
            obj.cmu = p.cmu;
            obj.damps = p.damps;
            obj.chi_n = p.chi_n;

            if isempty(obj.x0_codes)
                obj.mean = obj.rng.random(1, n);
            else
                ypea.internal.check(size(obj.x0_codes, 1) == 1, "x0 must be one solution: it is the initial mean");
                obj.mean = obj.x0_codes(1, :);
            end
            obj.sigma = obj.sigma0;
            obj.C = eye(n);
            obj.B = eye(n);
            obj.D = ones(1, n);
            obj.pc = zeros(1, n);
            obj.ps = zeros(1, n);
            obj.pop = obj.evaluate(obj.mean);  % the initial mean, so a best exists
        end

        function iterate(obj)
            n = obj.dim;
            lam_ = obj.lam;
            mu_ = numel(obj.weights);
            Z = obj.rng.standard_normal(lam_, n);
            % symmetric root C^(1/2) z = B D B' z (Hansen uses B D z, also valid): seeded runs then
            % do not depend on the signs or basis of the eigenvectors
            X = ypea.internal.CMAESCore.reflect(obj.mean + obj.sigma * ((Z * obj.B) .* obj.D) * obj.B');
            obj.pop = obj.evaluate(X);
            order = obj.argsort(obj.pop);
            order = order(1:mu_);
            Y = (obj.pop.X(order, :) - obj.mean) / obj.sigma;  % steps actually taken (after reflection)
            y_w = obj.weights * Y;
            obj.mean = obj.mean + obj.sigma * y_w;

            % C^(-1/2) y_w = B D^-1 B' y_w
            c_inv_sqrt_y = ((y_w * obj.B) ./ obj.D) * obj.B';
            cs_ = obj.cs;
            cc_ = obj.cc;
            obj.ps = (1 - cs_) * obj.ps + sqrt(cs_ * (2 - cs_) * obj.mu_eff) * c_inv_sqrt_y;
            ps_norm = norm(obj.ps);
            hsig = ps_norm / sqrt(1 - (1 - cs_)^(2 * obj.iter)) / obj.chi_n < 1.4 + 2 / (n + 1);
            obj.pc = (1 - cc_) * obj.pc + hsig * sqrt(cc_ * (2 - cc_) * obj.mu_eff) * y_w;

            rank_mu = (obj.weights' .* Y)' * Y;
            delta = (1 - hsig) * cc_ * (2 - cc_);
            obj.C = (1 - obj.c1 - obj.cmu + obj.c1 * delta) * obj.C ...
                + obj.c1 * (obj.pc' * obj.pc) + obj.cmu * rank_mu;
            % a huge step norm only caps sigma at 1 below: limit the exponent so exp cannot overflow
            obj.sigma = obj.sigma * exp(min((cs_ / obj.damps) * (ps_norm / obj.chi_n - 1), 700));
            obj.sigma = min(obj.sigma, 1);  % the whole search space is [0, 1]

            obj.C = (obj.C + obj.C') / 2;
            [obj.B, E] = eig(obj.C);
            obj.D = sqrt(max(diag(E)', 1e-20));
        end
    end
end
