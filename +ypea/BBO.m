classdef BBO < ypea.Algorithm
    %BBO Biogeography-based Optimization (Simon, 2008).
    %   Each solution is a habitat. The habitats are kept sorted from best to
    %   worst, and their emigration rates mu go linearly from 1 (best) to 0
    %   (worst), with immigration rates lambda = 1 - mu. Every feature k of
    %   habitat i immigrates with probability lambda_i from a habitat j ~= i
    %   chosen by roulette wheel on mu: x_ik + alpha * (x_jk - x_ik). Every
    %   feature then mutates with probability mutation_rate by a normal step.
    %   All new habitats are built from the same population (synchronous).
    %   The best keep_rate share of the old habitats is kept, and the rest of
    %   the population is filled with the best new habitats.
    %
    %   Settings
    %   keep_rate                Share of the best habitats kept from one
    %                            iteration to the next (elitism, default 0.2).
    %   alpha                    Migration step. 1 (the default) copies the
    %                            feature. Smaller values blend it with the
    %                            current one.
    %   mutation_rate            Probability that a feature mutates (default 0.1).
    %   mutation_step_size       Standard deviation of the mutation step, in
    %                            code units (default 0.05).
    %   mutation_step_size_damp  The step size is multiplied by this after
    %                            every iteration (default 0.99).
    %   pop_size                 Number of habitats (default 100), and the
    %                            common settings of ypea.Algorithm.
    %
    %   Unlike Simon (2008), each feature mutates with a fixed probability by a
    %   Gaussian step that shrinks over the run, and elitism keeps a share of
    %   the population.
    %
    %   Reference: Simon (2008), Biogeography-based optimization, IEEE
    %   Transactions on Evolutionary Computation 12(6), 702 to 713.

    properties (Constant)
        name = "Biogeography-based Optimization"
        short_name = "BBO"
    end

    properties
        keep_rate = 0.2
        alpha = 1
        mutation_rate = 0.1
        mutation_step_size = 0.05
        mutation_step_size_damp = 0.99
    end

    properties (Access = protected, Transient)
        keep = []
        mu = []
        lam = []
        sigma = []
    end

    methods
        function obj = BBO(varargin)
            obj@ypea.Algorithm(varargin{:});
        end

        function validate(obj)
            validate@ypea.Algorithm(obj);
            check = @ypea.internal.check;
            check(ypea.internal.is_real(obj.keep_rate, 0, 1), "keep_rate must be in [0, 1]");
            check(ypea.internal.is_real(obj.alpha, 0), "alpha must be nonnegative");
            check(ypea.internal.is_real(obj.mutation_rate, 0, 1), "mutation_rate must be in [0, 1]");
            check(ypea.internal.is_real(obj.mutation_step_size, 0), "mutation_step_size must be nonnegative");
            check(ypea.internal.is_real(obj.mutation_step_size_damp, 0) && obj.mutation_step_size_damp > 0, ...
                "mutation_step_size_damp must be positive");
        end
    end

    methods (Access = protected)
        function initialize(obj)
            n = obj.pop_size;
            obj.pop = obj.sorted(obj.initial_population());
            obj.keep = floor(obj.keep_rate * n + 0.5);   % halves round up
            obj.mu = linspace(1, 0, n)';
            obj.lam = 1 - obj.mu;
            obj.sigma = obj.mutation_step_size;
        end

        function iterate(obj)
            X = obj.pop.X;
            [n, d] = size(X);
            Xnew = X;
            if n > 1
                migrate = obj.rng.random(n, d) <= obj.lam;
                P = repmat(obj.mu', n, 1);
                P(1:n + 1:end) = 0;
                C = cumsum(P, 2);
                C = C ./ max(C(:, end), 1e-300);  % a zero row (n = 2, best habitat) never migrates
                u = obj.rng.random(n, d);
                src = zeros(n, d);
                for i = 1:n
                    src(i, :) = sum(C(i, :)' <= u(i, :), 1) + 1;
                end
                src = min(src, n);  % guards against round off in the last cumulative sum
                from = X(sub2ind([n, d], src, repmat(1:d, n, 1)));
                Xnew(migrate) = X(migrate) + obj.alpha * (from(migrate) - X(migrate));
            end
            mutate = obj.rng.random(n, d) <= obj.mutation_rate;
            Xnew = Xnew + mutate .* (obj.sigma * obj.rng.standard_normal(n, d));
            new = obj.sorted(obj.evaluate(Xnew));
            merged = ypea.Population.concat(obj.pop, new);
            rows = [1:obj.keep, n + (1:n - obj.keep)];
            obj.pop = obj.sorted(merged.rows(rows));
            obj.sigma = obj.sigma * obj.mutation_step_size_damp;
        end
    end
end
