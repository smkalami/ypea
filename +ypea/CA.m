classdef CA < ypea.Algorithm
    %CA Cultural Algorithm (Reynolds, 1994).
    %   A population space and a belief space (the culture) evolve together.
    %   In every iteration, the best accept_rate share of the population
    %   updates the culture, and the culture then moves every individual.
    %
    %   The belief space has two parts:
    %   - situational knowledge: the best accepted solution found so far,
    %   - normative knowledge: for every component j, an interval
    %     [xmin_j, xmax_j] with the scores L_j and U_j of the solutions that
    %     set its ends. An accepted solution moves the lower end when its
    %     component is below xmin_j or when it is better than L_j (and the
    %     same for the upper end). Scores are compared with the problem's
    %     comparator, so maximization and constraints work.
    %
    %   Settings
    %   accept_rate     Share of the population (sorted from best) that updates
    %                   the culture (default 0.2). At least two solutions are
    %                   accepted (one would give zero width intervals).
    %   influence_type  How the culture moves an individual (component j, N is
    %                   a standard normal number, size_j = xmax_j - xmin_j, s is
    %                   the situational solution):
    %                   1. normative size only: x_j += alpha * size_j * N
    %                   2. situational direction only: x_j moves toward s_j by
    %                      abs(0.1 * alpha * N)
    %                   3. both: x_j moves toward s_j by abs(alpha * size_j * N)
    %                   4. (default) normative size and direction: x_j moves up
    %                      by abs(alpha * size_j * N) when it is below xmin_j,
    %                      down when it is above xmax_j, and by
    %                      beta * alpha * size_j * N inside the interval
    %                   When x_j equals s_j (types 2 and 3) the step keeps its
    %                   random sign. The four types are CAEP(Ns), CAEP(Sd),
    %                   CAEP(Ns+Sd) and CAEP(Nsd) of Chung and Reynolds (1998),
    %                   Section 3.7, with every step multiplied by alpha. With
    %                   alpha=1, types 1 and 3, and type 4 with beta=0.2, are the
    %                   paper's operators. Type 2 uses the constant step
    %                   0.1 * alpha (the paper allows a constant or a
    %                   self-adapted step).
    %   alpha           Scale of every influence step (default 0.9).
    %   beta            Scaling factor of the step inside the normative interval
    %                   (type 4, default 0.2, the paper's value). Type 4 was
    %                   chosen on benchmark tests. With very small populations
    %                   (about 5) it can stall as the intervals shrink, and type
    %                   3 keeps moving toward the best solution.
    %   survival        "best" (default) keeps the best pop_size of parents and
    %                   offspring. "offspring" replaces every individual by its
    %                   offspring.
    %   pop_size        Population size (default 100), and the common settings
    %                   of ypea.Algorithm.
    %
    %   Every individual makes one offspring per iteration (pop_size
    %   evaluations), and the culture is then updated from the survivors.
    %
    %   References: R. G. Reynolds, "An introduction to cultural algorithms",
    %   Proceedings of the Third Annual Conference on Evolutionary
    %   Programming, 1994, pp. 131 to 139. C.-J. Chung and R. G. Reynolds,
    %   "CAEP: an evolution-based tool for real-valued function optimization
    %   using cultural algorithms", International Journal on Artificial
    %   Intelligence Tools, 7(3), 1998, pp. 239 to 291. R. G. Reynolds and
    %   C.-J. Chung, "Knowledge-based self-adaptation in evolutionary
    %   programming using cultural algorithms", Proceedings of the IEEE
    %   International Conference on Evolutionary Computation, 1997 (the source
    %   of the influence types).

    properties (Constant)
        name = "Cultural Algorithm"
        short_name = "CA"
    end

    properties
        accept_rate = 0.2
        influence_type = 4
        alpha = 0.9
        beta = 0.2
        survival = "best"
    end

    properties (SetAccess = protected, Transient)
        situational = []  % the best accepted solution, a one-row ypea.Population
        xmin = []         % lower ends of the normative intervals (1 x d)
        xmax = []         % upper ends (1 x d)
    end

    properties (Access = protected, Transient)
        accept_count = []
        LF = []
        LV = []
        UF = []
        UV = []
    end

    methods
        function obj = CA(varargin)
            obj@ypea.Algorithm(varargin{:});
        end

        function validate(obj)
            validate@ypea.Algorithm(obj);
            check = @ypea.internal.check;
            check(ypea.internal.is_real(obj.accept_rate, 0, 1) && obj.accept_rate > 0, "accept_rate must be in (0, 1]");
            check(ypea.internal.is_int(obj.influence_type) && obj.influence_type >= 1 && obj.influence_type <= 4, ...
                "influence_type must be 1, 2, 3 or 4");
            check(ypea.internal.is_real(obj.alpha, 0), "alpha must be nonnegative");
            check(ypea.internal.is_real(obj.beta, 0), "beta must be nonnegative");
            check(isscalar(string(obj.survival)) && any(string(obj.survival) == ["best", "offspring"]), ...
                "survival must be ""best"" or ""offspring""");
        end
    end

    methods (Access = protected)
        function initialize(obj)
            % halves round up, and at least two, or the normative intervals have zero width
            obj.accept_count = min(max(2, floor(obj.accept_rate * obj.pop_size + 0.5)), obj.pop_size);
            obj.pop = obj.sorted(obj.initial_population());
            d = obj.dim;
            worst = obj.problem.comparator.worst_value();
            obj.situational = obj.pop.rows(1);
            obj.xmin = Inf(1, d);
            obj.xmax = -Inf(1, d);
            obj.LF = repmat(worst, d, 1);
            obj.LV = Inf(d, 1);
            obj.UF = repmat(worst, d, 1);
            obj.UV = Inf(d, 1);
            obj.adjust_culture();
        end

        function adjust_culture(obj)
            %ADJUST_CULTURE Update the belief space with the accepted (best) part of the sorted population.
            cmp = obj.problem.comparator;
            for i = 1:min(obj.accept_count, length(obj.pop))
                p = obj.pop.rows(i);
                if obj.better(p, obj.situational)
                    obj.situational = p;
                end
                x = p.X;
                low = (x < obj.xmin) | cmp.better(p.F, p.V, obj.LF, obj.LV)';
                obj.xmin(low) = x(low);
                obj.LF(low) = p.F(1);
                obj.LV(low) = p.V(1);
                up = (x > obj.xmax) | cmp.better(p.F, p.V, obj.UF, obj.UV)';
                obj.xmax(up) = x(up);
                obj.UF(up) = p.F(1);
                obj.UV(up) = p.V(1);
            end
        end

        function iterate(obj)
            X = obj.pop.X;
            [n, d] = size(X);
            t = obj.influence_type;
            if t == 2
                size_ = 0.1;
            else
                size_ = obj.xmax - obj.xmin;
            end
            dx = obj.alpha * size_ .* obj.rng.standard_normal(n, d);
            if t == 2 || t == 3
                s = obj.situational.X;
                % toward s_j, the step keeps its random sign when x_j == s_j
                below = X < s;
                above = X > s;
                dx(below) = abs(dx(below));
                dx(above) = -abs(dx(above));
            elseif t == 4
                below = X < obj.xmin;
                above = X > obj.xmax;
                inside = ~below & ~above;
                dx(below) = abs(dx(below));
                dx(above) = -abs(dx(above));
                dx(inside) = obj.beta * dx(inside);
            end
            % survivors from parents and offspring (as in CAEP), or offspring only
            offspring = obj.evaluate(X + dx);
            if string(obj.survival) == "best"
                merged = ypea.Population.concat(obj.pop, offspring);
            else
                merged = offspring;
            end
            merged = obj.sorted(merged);
            obj.pop = merged.rows(1:min(obj.pop_size, length(merged)));
            obj.adjust_culture();
        end
    end
end
