classdef AntColonySystem < ypea.internal.AntColony
    %ANTCOLONYSYSTEM Ant Colony System (ACS).
    %   Each step takes the best choice (largest tau eta^beta) with
    %   probability q0, otherwise it draws one as AS does. After each step the
    %   ants, moving in parallel, pull the trail of the choice they made
    %   toward tau0 (local rate xi). After each colony only the choices of the
    %   best so far solution are updated: tau = (1 - rho) tau + rho / f_best.
    %   tau0 = 1 / (n f_nn), with n the number of choices per ant. ypea.ACS is
    %   a short name.
    %
    %   Settings
    %   pop_size  Ants (default 10).
    %   beta      Heuristic weight (default 2).
    %   rho       Global evaporation rate (default 0.1).
    %   xi        Local evaporation rate (default 0.1).
    %   q0        Probability of the best choice (default 0.9).
    %   alpha (default 1), heuristic, pheromone, tour, order and tau0, see
    %   ypea.internal.AntColony, and the common settings of ypea.Algorithm.
    %
    %   References: M. Dorigo and L. M. Gambardella, "Ant colony system: a
    %   cooperative learning approach to the traveling salesman problem", IEEE
    %   Transactions on Evolutionary Computation 1(1), 1997, 53 to 66. M.
    %   Dorigo and T. Stutzle, "Ant Colony Optimization", MIT Press, 2004,
    %   Chapter 3.

    properties (Constant)
        name = "Ant Colony System"
        short_name = "ACS"
    end

    properties
        xi = 0.1
        q0 = 0.9
    end

    methods
        function obj = AntColonySystem(varargin)
            obj@ypea.internal.AntColony(varargin{:});
        end

        function validate(obj)
            validate@ypea.internal.AntColony(obj);
            ypea.internal.check(ypea.internal.is_real(obj.xi, 0, 1), "xi must be in [0, 1].");
            ypea.internal.check(ypea.internal.is_real(obj.q0, 0, 1), "q0 must be in [0, 1].");
        end
    end

    methods (Access = protected)
        function init_defaults(obj)
            init_defaults@ypea.internal.AntColony(obj);
            obj.pop_size = 10;
        end

        function t = start_trail(obj, q)
            t = q / obj.cons.steps;
        end

        function local_update(obj, i, idx)
            % the trail of a choice just made moves toward the start trail, and so does its weight
            t = obj.tau{i};
            t(idx) = (1 - obj.xi) * t(idx) + obj.xi * obj.trail0;
            obj.tau{i} = t;
            obj.cons.W{i}(idx) = t(idx) .^ obj.alpha .* obj.eta{i}(idx);
        end

        function iterate(obj)
            hook = [];
            if obj.xi > 0
                hook = @(i, idx) obj.local_update(i, idx);
            end
            pop = obj.colony(obj.q0, hook);
            obj.quality(pop);  % may switch to ranks
            qb = obj.best_quality();
            U = obj.cons.used(obj.best.X);
            for i = 1:numel(obj.tau)
                idx = U{i};
                obj.tau{i}(idx) = (1 - obj.rho) * obj.tau{i}(idx) + obj.rho * qb;
            end
            obj.pop = pop;
        end
    end
end
