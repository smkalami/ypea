classdef NelderMead < ypea.Algorithm
    %NELDERMEAD Nelder-Mead simplex method with restarts (Nelder and Mead 1965, Lagarias et al. 1998).
    %   A local method for smooth problems with few variables. The simplex
    %   has d + 1 vertices, where d is the number of codes, so pop_size is
    %   not used. It starts at a random point x0, and vertex i is x0 with code
    %   i - 1 moved by initial_step (downward when the move would pass 1).
    %
    %   Each iteration sorts the simplex. With x1 the best vertex, xn the
    %   second worst, x the worst and c the centroid of all vertices but x:
    %   1. Reflect: r = c + reflection * (c - x).
    %   2. If r is better than x1, expand:
    %      e = c + expansion * reflection * (c - x). Keep the better of e and r.
    %   3. Else if r is better than xn, keep r.
    %   4. Else if r is better than x, contract outside:
    %      o = c + contraction * reflection * (c - x). Keep o if it is at least
    %      as good as r, otherwise shrink.
    %   5. Else contract inside: i = c - contraction * (c - x). Keep i if it
    %      is better than x, otherwise shrink.
    %   6. Shrink: every vertex but x1 moves to x1 + shrink * (v - x1).
    %
    %   Trial points are clipped to [0, 1]. Comparisons follow the problem's
    %   rules, so maximization and constraints work as usual. When the
    %   largest distance from x1 to another vertex falls below restart_tol,
    %   the method restarts from a new random point. The best solution is kept
    %   across restarts, so the whole budget is used.
    %
    %   Settings
    %   reflection, expansion, contraction, shrink
    %                 The coefficients rho, chi, gamma and sigma of Lagarias et
    %                 al. (default 1, 2, 0.5, 0.5).
    %   initial_step  Size of the initial simplex in code units (default 0.1).
    %   restart_tol   Simplex size below which the method restarts (default 1e-10).
    %   and the common settings of ypea.Algorithm. x0 must be one solution:
    %   the first starting point. The number of restarts is in
    %   result.extra.restarts.
    %
    %   References: J. A. Nelder and R. Mead, "A simplex method for function
    %   minimization", The Computer Journal 7(4), 1965, 308 to 313.
    %   J. C. Lagarias, J. A. Reeds, M. H. Wright and P. E. Wright,
    %   "Convergence properties of the Nelder-Mead simplex method in low
    %   dimensions", SIAM Journal on Optimization 9(1), 1998, 112 to 147.

    properties (Constant)
        name = "Nelder-Mead Simplex"
        short_name = "NM"
    end

    properties
        reflection = 1
        expansion = 2
        contraction = 0.5
        shrink = 0.5
        initial_step = 0.1
        restart_tol = 1e-10
    end

    properties (SetAccess = protected, Transient)
        restarts = 0  % restarts so far in the current run
    end

    methods
        function obj = NelderMead(varargin)
            obj@ypea.Algorithm(varargin{:});
        end

        function validate(obj)
            validate@ypea.Algorithm(obj);
            check = @ypea.internal.check;
            check(ypea.internal.is_real(obj.reflection, 0) && obj.reflection > 0, "reflection must be positive");
            check(ypea.internal.is_real(obj.expansion, 0) && obj.expansion > 1 && obj.expansion > obj.reflection, ...
                "expansion must be greater than 1 and than reflection");
            check(ypea.internal.is_real(obj.contraction, 0, 1) && obj.contraction > 0 && obj.contraction < 1, ...
                "contraction must be in (0, 1)");
            check(ypea.internal.is_real(obj.shrink, 0, 1) && obj.shrink > 0 && obj.shrink < 1, ...
                "shrink must be in (0, 1)");
            check(ypea.internal.is_real(obj.initial_step, 0, 1) && obj.initial_step > 0, ...
                "initial_step must be in (0, 1]");
            check(ypea.internal.is_real(obj.restart_tol, 0), "restart_tol must be nonnegative");
        end
    end

    methods (Access = protected)
        function init_defaults(obj)
            obj.pop_size = [];
            obj.auto_pop_size = true;
        end

        function extra = result_extra(obj)
            extra = struct("restarts", obj.restarts);
        end

        function initialize(obj)
            obj.restarts = 0;
            obj.start();
        end

        function start(obj)
            % the only random draw of the method: rng.random(1, d) at the start and at each restart
            d = obj.dim;
            if ~isempty(obj.x0_codes)  % the first start only
                ypea.internal.check(size(obj.x0_codes, 1) == 1, "x0 must be one solution: the first starting point");
                x0 = obj.x0_codes(1, :);
                obj.x0_codes = [];
            else
                x0 = obj.rng.random(1, d);
            end
            V = repmat(x0, d + 1, 1);
            step = repmat(obj.initial_step, 1, d);
            step(x0 + obj.initial_step > 1) = -obj.initial_step;
            diag_ = sub2ind([d + 1, d], (2:d + 1)', (1:d)');
            V(diag_) = V(diag_) + step';
            obj.pop = obj.evaluate(V);
        end

        function iterate(obj)
            pop = obj.sorted(obj.pop);
            best = pop.rows(1);
            spread = sqrt(sum((pop.X(2:end, :) - pop.X(1, :)) .^ 2, 2));
            if max(spread, [], 1) < obj.restart_tol
                obj.restarts = obj.restarts + 1;
                obj.start();
                return
            end
            n = length(pop);
            worst = pop.rows(n);
            second = pop.rows(n - 1);
            c = mean(pop.X(1:n - 1, :), 1);
            x = worst.X;

            r = obj.evaluate(c + obj.reflection * (c - x));
            new = [];
            if obj.better(r, best)
                % from c and the worst vertex, not from the clipped reflection (Lagarias et al. 1998)
                e = obj.evaluate(c + obj.expansion * obj.reflection * (c - x));
                if obj.better(e, r)
                    new = e;
                else
                    new = r;
                end
            elseif obj.better(r, second)
                new = r;
            elseif obj.better(r, worst)
                o = obj.evaluate(c + obj.contraction * obj.reflection * (c - x));
                if obj.no_worse(o, r)
                    new = o;
                end
            else
                i = obj.evaluate(c - obj.contraction * (c - x));
                if obj.better(i, worst)
                    new = i;
                end
            end

            if isempty(new)  % shrink toward the best vertex
                moved = obj.evaluate(best.X + obj.shrink * (pop.X(2:end, :) - best.X));
                obj.pop = ypea.Population.concat(best, moved);
            else
                obj.pop = ypea.Population.concat(pop.rows(1:n - 1), new);
            end
        end
    end
end
