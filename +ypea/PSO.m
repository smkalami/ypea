classdef PSO < ypea.Algorithm
    %PSO Particle Swarm Optimization with inertia weight (global best topology).
    %   Each particle moves by its velocity, which is pulled toward the
    %   particle's own best position and toward the best position of the
    %   swarm. A particle that leaves [0, 1] is clipped and the velocity
    %   components that left are reversed. The defaults, w from 0.9 to 0.4
    %   with max_velocity = 0.15, were chosen on benchmark tests. On
    %   random-key combinatorial problems (TSP or knapsack in the encoded
    %   space) use w=1, w_damp=0.99, w_final=[], max_velocity=[].
    %
    %   Settings
    %   w             Inertia weight at the start (default 0.9).
    %   w_damp        The inertia weight is multiplied by this after every
    %                 iteration, used only when w_final is empty (default 0.99).
    %   c1            Personal acceleration coefficient (default 2).
    %   c2            Global acceleration coefficient (default 2).
    %   w_final       If given, the inertia weight falls linearly from w to
    %                 w_final over the run (by the share of the run used,
    %                 progress()), and w_damp is ignored. The default is 0.4,
    %                 the common 0.9 to 0.4 schedule from the later work of Shi
    %                 and Eberhart. Empty damps w by w_damp instead.
    %   max_velocity  If given, each velocity component is clamped to
    %                 [-max_velocity, max_velocity] in code units (the search
    %                 space is [0, 1], so 0.15 is 15% of the range). The
    %                 default is 0.15. Empty gives no clamping.
    %   pop_size      Swarm size (default 100), and the common settings of
    %                 ypea.Algorithm.
    %
    %   alg.use_constriction_coeffs(phi1, phi2) sets the constriction
    %   coefficients of Clerc and Kennedy (2002).
    %
    %   References: J. Kennedy and R. Eberhart, "Particle swarm
    %   optimization", Proceedings of the IEEE International Conference on
    %   Neural Networks (ICNN), 1995. Y. Shi and R. Eberhart, "A modified
    %   particle swarm optimizer", IEEE World Congress on Computational
    %   Intelligence (WCCI), 1998. M. Clerc and J. Kennedy, "The particle
    %   swarm: explosion, stability, and convergence in a multidimensional
    %   complex space", IEEE Transactions on Evolutionary Computation 6(1),
    %   2002, 58 to 73.

    properties (Constant)
        name = "Particle Swarm Optimization"
        short_name = "PSO"
    end

    properties
        w = 0.9
        w_damp = 0.99
        c1 = 2
        c2 = 2
        w_final = 0.4
        max_velocity = 0.15
    end

    properties (Access = protected, Transient)
        velocity = []
        pbest = []
        w_now = []
    end

    methods
        function obj = PSO(varargin)
            obj@ypea.Algorithm(varargin{:});
        end

        function validate(obj)
            validate@ypea.Algorithm(obj);
            check = @ypea.internal.check;
            check(ypea.internal.is_real(obj.w, 0), "w must be nonnegative");
            check(ypea.internal.is_real(obj.w_damp, 0, 1) && obj.w_damp > 0, "w_damp must be in (0, 1]");
            check(ypea.internal.is_real(obj.c1, 0) && ypea.internal.is_real(obj.c2, 0), ...
                "c1 and c2 must be nonnegative");
            check(isempty(obj.w_final) || ypea.internal.is_real(obj.w_final, 0), ...
                "w_final must be nonnegative or empty");
            check(isempty(obj.max_velocity) || (ypea.internal.is_real(obj.max_velocity, 0) && obj.max_velocity > 0), ...
                "max_velocity must be positive or empty");
        end

        function obj = use_constriction_coeffs(obj, phi1, phi2)
            %USE_CONSTRICTION_COEFFS Set w, c1 and c2 to the Type 1'' constriction of Clerc and Kennedy (2002), kappa = 1.
            %   alg.use_constriction_coeffs(phi1=2.05, phi2=2.05)
            %   chi = 2 / (phi - 2 + sqrt(phi^2 - 4 phi)) with phi = phi1 + phi2
            %   (about 0.7298 for 4.1), w = chi, c1 = chi phi1, c2 = chi phi2,
            %   w_damp = 1, and no w_final or max_velocity. If phi1 + phi2 is
            %   below 4, both are scaled up so their sum is 4 (the paper keeps
            %   phi and uses chi = kappa).
            if nargin < 2
                phi1 = 2.05;
            end
            if nargin < 3
                phi2 = 2.05;
            end
            ypea.internal.check(ypea.internal.is_real(phi1, 0) && ypea.internal.is_real(phi2, 0) && phi1 + phi2 > 0, ...
                "phi1 and phi2 must be nonnegative with a positive sum");
            phi = phi1 + phi2;
            if phi < 4
                phi1 = 4 * phi1 / phi;
                phi2 = 4 * phi2 / phi;
                phi = 4;
            end
            chi = 2 / (phi - 2 + sqrt(phi^2 - 4 * phi));
            obj.w = chi;
            obj.w_damp = 1;
            obj.c1 = chi * phi1;
            obj.c2 = chi * phi2;
            obj.w_final = [];       % a constant w and no limit, as in the paper
            obj.max_velocity = [];
        end
    end

    methods (Access = protected)
        function initialize(obj)
            obj.pop = obj.initial_population();
            obj.velocity = zeros(size(obj.pop.X));
            obj.pbest = obj.pop;
            obj.w_now = obj.w;
        end

        function iterate(obj)
            X = obj.pop.X;
            V = obj.velocity;
            if ~isempty(obj.w_final)
                obj.w_now = obj.w + (obj.w_final - obj.w) * obj.progress();
            end
            r1 = obj.rng.random(size(X));
            r2 = obj.rng.random(size(X));
            V = obj.w_now * V + obj.c1 * r1 .* (obj.pbest.X - X) + obj.c2 * r2 .* (obj.best.X - X);
            if ~isempty(obj.max_velocity)
                V = min(max(V, -obj.max_velocity), obj.max_velocity);
            end
            X = X + V;
            out = X < 0 | X > 1;
            V(out) = -V(out);
            obj.velocity = V;
            obj.pop = obj.evaluate(X);
            obj.pbest = obj.pbest.replace(obj.better(obj.pop, obj.pbest), obj.pop);
            if isempty(obj.w_final)
                obj.w_now = obj.w_now * obj.w_damp;
            end
        end
    end
end
