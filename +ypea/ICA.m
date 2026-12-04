classdef ICA < ypea.Algorithm
    %ICA Imperialist Competitive Algorithm (Atashpaz-Gargari and Lucas, 2007).
    %   The population is split into countries. The best empire_count
    %   countries are imperialists, and the others are colonies shared among
    %   them. In every iteration the colonies move toward their imperialist
    %   (assimilation), some countries change at random (revolution), a
    %   colony that becomes better than its imperialist takes its place, and
    %   the empires compete: the weakest colony of the weakest empire goes to
    %   another empire. When the weakest empire has no colonies left, it
    %   collapses, and its imperialist becomes a colony of another empire.
    %   Only the weakest empire is checked, so an empty empire lasts until it
    %   is the weakest. With one empire left, the run continues with
    %   assimilation and revolution.
    %
    %   Settings
    %   pop_size                   Number of countries, imperialists and
    %                              colonies (default 100).
    %   empire_count               Number of empires (imperialists) at the
    %                              start, at least 2 and less than pop_size
    %                              (default 10). The other
    %                              pop_size - empire_count countries are colonies.
    %   selection_pressure         Pressure of the power-based probabilities
    %                              (default 1, see below).
    %   assimilation_coeff         beta. Each colony component moves by
    %                              beta * U(0, 1) times its distance to the
    %                              imperialist (default 2).
    %   revolution_prob            Probability that a colony makes a revolution
    %                              (a random Gaussian move) in an iteration
    %                              (default 0.05).
    %   revolution_rate            Fraction of the code components changed by a
    %                              revolution (default 0.1).
    %   revolution_step_size       Initial standard deviation of the revolution,
    %                              in code units (default 0.1).
    %   revolution_step_size_damp  The step size is multiplied by this after
    %                              every iteration (default 0.99).
    %   zeta                       Weight of the mean colony cost in the total
    %                              cost of an empire (default 0.1, the paper's xi).
    %   competition                "paper" (default) uses the rule of the paper:
    %                              with normalized total costs
    %                              NTC_k = TC_k - max(TC), the possession
    %                              probability is P_k = |NTC_k| / sum |NTC|, and
    %                              the empire with the largest P_k - U(0, 1)
    %                              wins. "roulette" draws the empire that wins
    %                              the weakest colony with the probabilities below.
    %   and the common settings of ypea.Algorithm. The defaults are the
    %   paper's values.
    %
    %   Rank-based costs: every cost is the normalized rank of a country in
    %   the whole population, c = rank / (pop_size - 1), from 0 (best) to 1
    %   (worst), so the method works for maximization, any objective scale,
    %   and constraints. The total cost of empire k is
    %   TC_k = c(imperialist) + zeta * mean(c(colonies)), or c(imperialist)
    %   without colonies. Probabilities are p_k proportional to
    %   exp(-selection_pressure * x_k / max(x)), where x is the imperialist
    %   costs (initial split) or the total costs (competition). In the
    %   competition the weakest empire gets p = 0.
    %
    %   Unlike the paper, the power is exponential in rank-based costs, and
    %   assimilation draws an independent U(0, beta) factor per component
    %   instead of using a random angle. The paper does not describe
    %   revolution: here each imperialist tries one Gaussian move per
    %   iteration and keeps it only if it is better, while a revolved colony
    %   always keeps it.
    %
    %   During a run, empire_of(i) is the empire of country i, and
    %   imperialists(k) is the country that rules empire k.
    %
    %   Reference: E. Atashpaz-Gargari and C. Lucas, "Imperialist competitive
    %   algorithm: an algorithm for optimization inspired by imperialistic
    %   competition," IEEE Congress on Evolutionary Computation, 2007,
    %   pp. 4661 to 4667.

    properties (Constant)
        name = "Imperialist Competitive Algorithm"
        short_name = "ICA"
    end

    properties
        empire_count = 10
        selection_pressure = 1
        assimilation_coeff = 2
        revolution_prob = 0.05
        revolution_rate = 0.1
        revolution_step_size = 0.1
        revolution_step_size_damp = 0.99
        zeta = 0.1
        competition = "paper"
    end

    properties (Dependent)
        colony_count  % pop_size - empire_count
    end

    properties (SetAccess = protected, Transient)
        imperialists = []  % column: the country that rules each empire
        empire_of = []     % column: the empire of each country
    end

    properties (Access = protected, Transient)
        sigma = []
    end

    methods
        function obj = ICA(varargin)
            obj@ypea.Algorithm(varargin{:});
        end

        function v = get.colony_count(obj)
            v = obj.pop_size - obj.empire_count;
        end

        function validate(obj)
            validate@ypea.Algorithm(obj);
            check = @ypea.internal.check;
            check(ypea.internal.is_int(obj.empire_count, 2) && obj.empire_count < obj.pop_size, ...
                "empire_count must be an integer, at least 2 and less than pop_size");
            check(ypea.internal.is_real(obj.selection_pressure, 0), "selection_pressure must be nonnegative");
            check(ypea.internal.is_real(obj.assimilation_coeff, 0), "assimilation_coeff must be nonnegative");
            check(ypea.internal.is_real(obj.revolution_prob, 0, 1), "revolution_prob must be in [0, 1]");
            check(ypea.internal.is_real(obj.revolution_rate, 0, 1), "revolution_rate must be in [0, 1]");
            check(ypea.internal.is_real(obj.revolution_step_size, 0), "revolution_step_size must be nonnegative");
            check(ypea.internal.is_real(obj.revolution_step_size_damp, 0) && obj.revolution_step_size_damp > 0, ...
                "revolution_step_size_damp must be positive");
            check(ypea.internal.is_real(obj.zeta, 0), "zeta must be nonnegative");
            check(isscalar(string(obj.competition)) && any(string(obj.competition) == ["roulette", "paper"]), ...
                "competition must be ""roulette"" or ""paper""");
        end
    end

    methods (Static)
        function counts = colony_split(costs, colony_count, selection_pressure)
            %COLONY_SPLIT Colonies of each empire at the start, from the imperialist costs.
            %   The paper's deterministic split: colony counts proportional to
            %   power, rounded by largest remainder so they add up to colony_count.
            share = ypea.ICA.power_probs(costs(:), selection_pressure) * colony_count;
            counts = floor(share);
            extra = colony_count - sum(counts, 1);
            [~, order] = sort(counts - share, 1);
            counts(order(1:extra)) = counts(order(1:extra)) + 1;
        end

        function p = power_probs(x, selection_pressure)
            %POWER_PROBS Probabilities proportional to exp(-selection_pressure * x / max(x)).
            top = max(x, [], 1);
            if top > 0
                x = x / top;
            end
            p = exp(-selection_pressure * x);
            p = p / sum(p, 1);
        end
    end

    methods (Access = protected)
        function c = costs(obj)
            %COSTS Rank based cost of every country, 0 (best) to 1 (worst).
            c = obj.ranks(obj.pop) / max(length(obj.pop) - 1, 1);
        end

        function counts = colony_counts(obj)
            counts = accumarray(obj.empire_of, 1, [numel(obj.imperialists), 1]) - 1;
        end

        function tc = total_costs(obj, c)
            k = numel(obj.imperialists);
            counts = obj.colony_counts();
            col_sum = accumarray(obj.empire_of, c, [k, 1]) - c(obj.imperialists);
            mean_col = zeros(k, 1);
            has = counts > 0;
            mean_col(has) = col_sum(has) ./ counts(has);
            tc = c(obj.imperialists) + obj.zeta * mean_col;
        end

        function initialize(obj)
            obj.pop = obj.sorted(obj.initial_population());
            k = obj.empire_count;
            obj.imperialists = (1:k)';
            c = obj.costs();
            counts = ypea.ICA.colony_split(c(1:k), obj.colony_count, obj.selection_pressure);
            obj.empire_of = zeros(obj.pop_size, 1);
            obj.empire_of(1:k) = obj.imperialists;
            obj.empire_of(k + obj.rng.permutation(obj.colony_count)) = repelem((1:k)', counts);
            obj.sigma = obj.revolution_step_size;
        end

        function Y = revolve(obj, X)
            [n, d] = size(X);
            m = ceil(obj.revolution_rate * d);
            [~, cols] = sort(obj.rng.random(n, d), 2);
            cols = cols(:, 1:m);
            Y = X;
            where = sub2ind([n, d], repmat((1:n)', 1, m), cols);
            Y(where) = Y(where) + obj.sigma * obj.rng.standard_normal(n, m);
        end

        function set_rows(obj, idx, src, rows)
            % copy rows of src into rows idx of the population
            obj.pop.X(idx, :) = src.X(rows, :);
            obj.pop.F(idx, :) = src.F(rows, :);
            obj.pop.V(idx) = src.V(rows);
        end

        function iterate(obj)
            n = length(obj.pop);
            imps = obj.imperialists;
            ruler = imps(obj.empire_of);
            colony = ruler ~= (1:n)';

            % assimilation (imperialists do not move, since their distance is zero)
            X = obj.pop.X;
            Xc = X + obj.assimilation_coeff * obj.rng.random(size(X)) .* (X(ruler, :) - X);
            rev = colony & (obj.rng.random(n, 1) < obj.revolution_prob);
            Xc(rev, :) = obj.revolve(Xc(rev, :));
            trial_imp = obj.revolve(X(imps, :));

            new = obj.evaluate([Xc(colony, :); trial_imp]);
            nc = sum(colony);
            obj.set_rows(find(colony), new, (1:nc)');
            keep = obj.better(new.rows(nc + 1:length(new)), obj.pop.rows(imps));
            obj.set_rows(imps(keep), new, nc + find(keep));

            % exchange: the best country of each empire becomes its imperialist
            r = obj.ranks(obj.pop);
            for k = 1:numel(imps)
                members = find(obj.empire_of == k);
                [~, b] = min(r(members), [], 1);
                best = members(b);
                if r(best) < r(imps(k))
                    imps(k) = best;
                end
            end
            obj.imperialists = imps;

            obj.compete(r / max(n - 1, 1));
            obj.sigma = obj.sigma * obj.revolution_step_size_damp;
        end

        function compete(obj, c)
            %COMPETE Imperialistic competition and collapse of empires without colonies.
            k = numel(obj.imperialists);
            if k == 1
                return
            end
            tc = obj.total_costs(c);
            [~, weakest] = max(tc, [], 1);
            % draw only among the other empires, so the weakest can never win its own colony
            others = find((1:k)' ~= weakest);
            if string(obj.competition) == "paper"
                ntc = abs(tc(others) - max(tc, [], 1));  % the paper's normalized total costs
                if sum(ntc, 1) > 0
                    p = ntc / sum(ntc, 1);
                else
                    p = ones(k - 1, 1) / (k - 1);
                end
            else
                p = ypea.ICA.power_probs(tc, obj.selection_pressure);
                p = p(others);
                p = p / sum(p, 1);
            end
            members = find(obj.empire_of == weakest);
            colonies = members(members ~= obj.imperialists(weakest));
            if ~isempty(colonies)
                [~, w] = max(c(colonies), [], 1);
                obj.empire_of(colonies(w)) = obj.winner(others, p);
            end
            if numel(colonies) <= 1
                % the weakest empire has no colonies left: its imperialist joins another empire
                obj.empire_of(obj.imperialists(weakest)) = obj.winner(others, p);
                obj.imperialists(weakest) = [];
                above = obj.empire_of > weakest;
                obj.empire_of(above) = obj.empire_of(above) - 1;
            end
        end

        function e = winner(obj, others, p)
            if string(obj.competition) == "paper"
                [~, i] = max(p - obj.rng.random(numel(others), 1), [], 1);
            else
                i = obj.rng.choice(numel(others), [1, 1], p);
            end
            e = others(i);
        end
    end
end
