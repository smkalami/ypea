classdef JADE < ypea.internal.AdaptiveDE
    %JADE Adaptive DE with an optional external archive (Zhang and Sanderson, 2009).
    %   Strategy DE/current-to-pbest/1/bin. Each trial vector i gets
    %   CR_i ~ N(mu_CR, 0.1) clipped to [0, 1] and F_i ~ Cauchy(mu_F, 0.1),
    %   drawn again while F_i <= 0 and truncated to 1. After each iteration,
    %   with S_CR and S_F the values of the successful trial vectors,
    %   mu_CR = (1 - c) mu_CR + c mean(S_CR) and
    %   mu_F = (1 - c) mu_F + c lehmer_mean(S_F). Both start at 0.5. A trial
    %   vector replaces its parent only when it is strictly better (Table I
    %   of the paper keeps the parent on ties).
    %
    %   Settings
    %   pop_size     Population size N (default 100).
    %   p_best_rate  p, the fraction of the best members that pbest is drawn
    %                from (default 0.05).
    %   c            Learning rate of mu_CR and mu_F (default 0.1).
    %   archive      Keep the external archive of replaced parents, at most N
    %                members (default true).
    %   and the common settings of ypea.Algorithm.
    %
    %   Reference: J. Zhang and A. C. Sanderson, "JADE: Adaptive differential
    %   evolution with optional external archive", IEEE Transactions on
    %   Evolutionary Computation 13(5), 945 to 958 (2009).

    properties (Constant)
        name = "Adaptive Differential Evolution with Optional External Archive"
        short_name = "JADE"
    end

    properties
        p_best_rate = 0.05
        c = 0.1
        archive = true
    end

    properties (SetAccess = protected, Transient)
        mu_f = []
        mu_cr = []
    end

    methods
        function obj = JADE(varargin)
            obj@ypea.internal.AdaptiveDE(varargin{:});
        end

        function validate(obj)
            validate@ypea.internal.AdaptiveDE(obj);
            check = @ypea.internal.check;
            check(ypea.internal.is_real(obj.p_best_rate, 0, 1) && obj.p_best_rate > 0, "p_best_rate must be in (0, 1]");
            check(ypea.internal.is_real(obj.c, 0, 1), "c must be in [0, 1]");
            check(islogical(obj.archive) && isscalar(obj.archive), "archive must be true or false");
        end
    end

    methods (Access = protected)
        function tf = strict_replacement(~)
            tf = true;
        end

        function init_memory(obj)
            obj.mu_f = 0.5;
            obj.mu_cr = 0.5;
        end

        function [F, CR] = sample(obj, n)
            F = obj.cauchy_f(repmat(obj.mu_f, n, 1));
            CR = obj.normal_cr(repmat(obj.mu_cr, n, 1));
        end

        function p = p_rates(obj, n)
            p = repmat(obj.p_best_rate, n, 1);
        end

        function update_memory(obj, s_f, s_cr, ~)
            obj.mu_cr = (1 - obj.c) * obj.mu_cr + obj.c * mean(s_cr, 1);
            obj.mu_f = (1 - obj.c) * obj.mu_f + obj.c * sum(s_f .^ 2, 1) / sum(s_f, 1);
        end

        function m = archive_size(obj, n)
            m = n * obj.archive;
        end
    end
end
