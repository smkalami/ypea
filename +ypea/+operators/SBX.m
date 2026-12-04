classdef SBX < ypea.operators.Crossover
    %SBX Simulated binary crossover (SBX) in the code space, bounded to [0, 1].
    %   op = ypea.operators.SBX(eta=20, prob=0.9, prob_var=0.5)
    %
    %   Each pair of parents is crossed with probability prob, and then each
    %   component with probability prob_var. A crossed component spreads the
    %   two parent values by a factor drawn from a polynomial distribution
    %   with index eta (larger values keep the children closer to the
    %   parents). The bounded form takes the distance to the bounds into
    %   account, so no child leaves [0, 1], and the two children are swapped
    %   with probability 1/2. Components whose parent values differ by less
    %   than 1e-14 are copied.
    %
    %   The defaults (eta = 20, prob = 0.9) are the NSGA-II settings of Deb
    %   et al. (2002). The bounded form and prob_var = 0.5 follow Deb's
    %   NSGA-II reference code.
    %
    %   References: Deb and Agrawal (1995), Simulated binary crossover for
    %   continuous search space, Complex Systems 9, 115 to 148. Deb, Pratap,
    %   Agarwal and Meyarivan (2002), IEEE Transactions on Evolutionary
    %   Computation 6(2), 182 to 197.

    properties (SetAccess = private)
        eta = 20
        prob = 0.9
        prob_var = 0.5
    end

    methods
        function obj = SBX(varargin)
            o = ypea.internal.parse_args(varargin, ["eta", "prob", "prob_var"], ...
                struct("eta", 20, "prob", 0.9, "prob_var", 0.5), "ypea.operators.SBX");
            ypea.internal.check(ypea.internal.is_real(o.eta, 0), "eta must be a nonnegative number");
            ypea.internal.check(ypea.internal.is_real(o.prob, 0, 1) && ypea.internal.is_real(o.prob_var, 0, 1), ...
                "prob and prob_var must be in [0, 1]");
            obj.eta = double(o.eta);
            obj.prob = double(o.prob);
            obj.prob_var = double(o.prob_var);
        end

        function [y1, y2] = apply(obj, x1, x2, rng)
            x1 = min(max(x1, 0), 1);
            x2 = min(max(x2, 0), 1);
            [n, d] = size(x1);
            pair = rng.random(n, 1) <= obj.prob;
            var = rng.random(n, d) <= obj.prob_var;
            u = rng.random(n, d);
            swap_ = rng.random(n, d) <= 0.5;
            lo = min(x1, x2);
            hi = max(x1, x2);
            diff = hi - lo;
            cross = pair & var & (diff > 1e-14);
            diff(~cross) = 1;   % avoids dividing by zero where nothing is crossed
            e = obj.eta + 1;
            c1 = min(max(0.5 * (lo + hi - spread(1 + 2 * lo ./ diff) .* diff), 0), 1);
            c2 = min(max(0.5 * (lo + hi + spread(1 + 2 * (1 - hi) ./ diff) .* diff), 0), 1);
            first = c1;
            second = c2;
            first(swap_) = c2(swap_);
            second(swap_) = c1(swap_);
            y1 = x1;
            y2 = x2;
            y1(cross) = first(cross);
            y2(cross) = second(cross);

            function s = spread(beta)
                alpha = 2 - beta .^ -e;
                s = (1 ./ (2 - u .* alpha)) .^ (1 / e);
                low = u <= 1 ./ alpha;
                s(low) = (u(low) .* alpha(low)) .^ (1 / e);
            end
        end

        function s = describe(obj)
            s = sprintf("SBX(eta=%g, prob=%g, prob_var=%g)", obj.eta, obj.prob, obj.prob_var);
        end
    end
end
