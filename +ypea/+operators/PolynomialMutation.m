classdef PolynomialMutation < ypea.operators.Mutation
    %POLYNOMIALMUTATION Polynomial mutation in the code space, bounded to [0, 1].
    %   op = ypea.operators.PolynomialMutation(eta=20, prob=[])
    %
    %   Each component changes with probability prob (empty means 1/d for d
    %   code components). The change follows a polynomial distribution with
    %   index eta (larger values give smaller changes), scaled so that the
    %   result stays in [0, 1].
    %
    %   The defaults (eta = 20, prob = 1/d) are the NSGA-II settings of Deb
    %   et al. (2002). The bounded form follows Deb's NSGA-II reference code.
    %
    %   References: Deb and Goyal (1996), A combined genetic adaptive search
    %   (GeneAS) for engineering design, Computer Science and Informatics
    %   26(4), 30 to 45. Deb et al. (2002).

    properties (SetAccess = private)
        eta = 20
        prob = []
    end

    methods
        function obj = PolynomialMutation(varargin)
            o = ypea.internal.parse_args(varargin, ["eta", "prob"], struct("eta", 20, "prob", []), ...
                "ypea.operators.PolynomialMutation");
            ypea.internal.check(ypea.internal.is_real(o.eta, 0), "eta must be a nonnegative number");
            ypea.internal.check(isempty(o.prob) || ypea.internal.is_real(o.prob, 0, 1), "prob must be in [0, 1] or empty");
            obj.eta = double(o.eta);
            obj.prob = o.prob;
        end

        function y = apply(obj, x, rng)
            x = min(max(x, 0), 1);
            [n, d] = size(x);
            p = obj.prob;
            if isempty(p)
                p = 1 / d;
            end
            flag = rng.random(n, d) <= p;
            u = rng.random(n, d);
            e = obj.eta + 1;
            low = u <= 0.5;
            val = 2 * (1 - u) + 2 * (u - 0.5) .* x .^ e;
            val(low) = 2 * u(low) + (1 - 2 * u(low)) .* (1 - x(low)) .^ e;
            delta = 1 - val .^ (1 / e);
            delta(low) = val(low) .^ (1 / e) - 1;
            moved = min(max(x + delta, 0), 1);
            y = x;
            y(flag) = moved(flag);
        end

        function s = describe(obj)
            if isempty(obj.prob)
                s = sprintf("PolynomialMutation(eta=%g, prob=[])", obj.eta);
            else
                s = sprintf("PolynomialMutation(eta=%g, prob=%g)", obj.eta, obj.prob);
            end
        end
    end
end
