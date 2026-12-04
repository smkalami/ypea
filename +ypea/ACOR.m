classdef ACOR < ypea.Algorithm
    %ACOR Ant Colony Optimization for Continuous Domains (Socha and Dorigo, 2008).
    %   The archive holds the pop_size best solutions found so far (the
    %   paper's k), sorted from best to worst. Solution l (counted from 1) has
    %   the weight w_l = exp(-(l - 1)^2 / (2 q^2 k^2)) / (q k sqrt(2 pi)). Each
    %   new solution picks one guide l with probability proportional to w_l
    %   and samples every component i from a normal distribution with mean
    %   s_l,i and standard deviation zeta * sum_e |s_e,i - s_l,i| / (k - 1).
    %   The new solutions are merged with the archive and the best k are kept.
    %
    %   Settings
    %   pop_size      Archive size k (default 100).
    %   sample_count  Number of new solutions (ants) per iteration, the
    %                 paper's m (default 50).
    %   q             Intensification factor (default 0.5). Small values favor
    %                 the best solutions.
    %   zeta          Deviation distance ratio, the paper's xi (default 1).
    %                 Larger values slow convergence.
    %   and the common settings of ypea.Algorithm.
    %
    %   The paper's tuned values (k = 50, m = 2, q = 0.0001, xi = 0.85) did no
    %   better overall than the defaults on benchmark tests. Unlike the paper,
    %   which rotates the coordinate system of each ant, every component is
    %   sampled along its own axis, so rotated functions are harder.
    %
    %   Reference: Socha, K. and Dorigo, M. (2008). Ant colony optimization
    %   for continuous domains. European Journal of Operational Research,
    %   185(3), 1155 to 1173.

    properties (Constant)
        name = "Ant Colony Optimization for Continuous Domains"
        short_name = "ACOR"
    end

    properties
        sample_count = 50
        q = 0.5
        zeta = 1
    end

    properties (Access = protected, Transient)
        weights = []
    end

    methods
        function obj = ACOR(varargin)
            obj@ypea.Algorithm(varargin{:});
        end

        function validate(obj)
            validate@ypea.Algorithm(obj);
            check = @ypea.internal.check;
            check(obj.pop_size >= 2, "ACOR needs pop_size >= 2");
            check(ypea.internal.is_int(obj.sample_count, 1), "sample_count must be a positive integer");
            check(ypea.internal.is_real(obj.q, 0) && obj.q > 0, "q must be positive");
            check(ypea.internal.is_real(obj.zeta, 0) && obj.zeta > 0, "zeta must be positive");
        end
    end

    methods (Access = protected)
        function initialize(obj)
            k = obj.pop_size;
            obj.pop = obj.sorted(obj.initial_population());
            qk = obj.q * k;
            w = exp(-0.5 * ((0:k - 1)' / qk) .^ 2) / (qk * sqrt(2 * pi));
            obj.weights = w / sum(w, 1);
        end

        function iterate(obj)
            S = obj.pop.X;
            [k, d] = size(S);
            m = obj.sample_count;
            % one guide per new solution, used for all its components
            guide = obj.rng.choice(k, [m, 1], obj.weights);
            mean_ = S(guide, :);
            sigma = zeros(m, d);
            for i = 1:m
                sigma(i, :) = obj.zeta * sum(abs(mean_(i, :) - S), 1) / (k - 1);
            end
            X = mean_ + sigma .* obj.rng.standard_normal(m, d);
            % archive first, so the stable sort keeps old solutions on ties
            merged = obj.sorted(ypea.Population.concat(obj.pop, obj.evaluate(X)));
            obj.pop = merged.rows(1:k);
        end
    end
end
