classdef FA < ypea.Algorithm
    %FA Firefly Algorithm (Yang, 2009 and 2010).
    %   Every firefly moves toward each brighter (better) firefly in turn.
    %   The attractiveness of firefly j seen from firefly i is
    %   beta = beta_base * exp(-gamma * r^m), where r is their distance in
    %   code space divided by sqrt(d), the largest possible distance. One move is
    %
    %       x_i = x_i + beta * U(0, 1) * (x_j - x_i) + alpha * delta * U(-1, 1)
    %
    %   with U drawn for every component. The brightest firefly has no
    %   brighter neighbor and makes a random walk,
    %   x_i = x_i + alpha * delta * U(-1, 1). Brightness is the rank given by
    %   the comparator at the start of the iteration, so maximization and
    %   constraints work. After all moves, each firefly is evaluated once, so
    %   an iteration costs pop_size evaluations. The new fireflies are merged
    %   with the old ones and the best pop_size are kept. alpha is multiplied
    %   by alpha_damp after every iteration.
    %
    %   Settings
    %   gamma       Light absorption coefficient (default 1).
    %   beta_base   Attractiveness at distance zero (default 2).
    %   alpha       Initial randomization (mutation) coefficient (default 0.2).
    %   alpha_damp  Damping factor of alpha per iteration (default 0.99).
    %   delta       Scale of the random step alpha * delta * U(-1, 1), in code
    %               units (default 0.05).
    %   m           Exponent of the distance in the attractiveness (default 2).
    %   pop_size    Number of fireflies (default 100), and the common settings
    %               of ypea.Algorithm.
    %
    %   With the default beta_base = 2 the mean attraction is 1, as with
    %   beta_0 = 1 in the paper.
    %
    %   References: X.-S. Yang, "Firefly algorithms for multimodal
    %   optimization", Stochastic Algorithms: Foundations and Applications
    %   (SAGA 2009), LNCS 5792, pp. 169 to 178. X.-S. Yang, "Nature-Inspired
    %   Metaheuristic Algorithms", 2nd edition, Luniver Press, 2010.

    properties (Constant)
        name = "Firefly Algorithm"
        short_name = "FA"
    end

    properties
        gamma = 1
        beta_base = 2
        alpha = 0.2
        alpha_damp = 0.99
        delta = 0.05
        m = 2
    end

    properties (Access = protected, Transient)
        alpha_now = []
    end

    methods
        function obj = FA(varargin)
            obj@ypea.Algorithm(varargin{:});
        end

        function validate(obj)
            validate@ypea.Algorithm(obj);
            check = @ypea.internal.check;
            positive = ["beta_base", "alpha", "alpha_damp", "delta"];
            for name = positive
                check(ypea.internal.is_real(obj.(name)) && obj.(name) > 0, name + " must be positive");
            end
            check(ypea.internal.is_real(obj.gamma, 0), "gamma must be nonnegative");
            check(ypea.internal.is_real(obj.m, 1), "m must be at least 1");
        end
    end

    methods (Access = protected)
        function initialize(obj)
            obj.pop = obj.initial_population();
            obj.alpha_now = obj.alpha;
        end

        function iterate(obj)
            pop = obj.sorted(obj.pop);
            old = pop.X;
            [n, d] = size(old);
            rank = obj.ranks(pop);
            X = old;
            step = obj.alpha_now * obj.delta;
            % firefly j (in order from the brightest) attracts every dimmer firefly i
            for j = 1:n
                i = rank > rank(j);
                if ~any(i)
                    continue
                end
                diff = old(j, :) - X(i, :);
                r = sqrt(sum(diff .^ 2, 2)) / sqrt(d);
                beta = obj.beta_base * exp(-obj.gamma * r .^ obj.m);
                X(i, :) = X(i, :) + beta .* obj.rng.random(size(diff)) .* diff ...
                    + step * obj.rng.uniform(-1, 1, size(diff));
            end
            % the brightest fireflies (no brighter neighbor) make a random walk
            top = rank == 0;
            X(top, :) = X(top, :) + step * obj.rng.uniform(-1, 1, nnz(top), d);
            new = obj.evaluate(X);
            merged = obj.sorted(ypea.Population.concat(pop, new));
            obj.pop = merged.rows(1:n);
            obj.alpha_now = obj.alpha_now * obj.alpha_damp;
        end
    end
end
