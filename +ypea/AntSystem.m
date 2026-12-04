classdef AntSystem < ypea.internal.AntColony
    %ANTSYSTEM Ant System (AS), with the elitist (EAS) and rank-based (AS_rank) variants.
    %   Every ant deposits Q / f on its choices after evaporation.
    %   elitist=e adds e Q / f_best on the best so far solution (EAS), and
    %   rank=w lets only the w - 1 best ants of the colony deposit, weighted
    %   w - r by their rank r, plus w on the best so far (AS_rank). The start
    %   trail is m / f_nn, (e + m) / (rho f_nn) or w (w - 1) / (2 rho f_nn)
    %   (Box 3.1 of the book), where f_nn is the value of the greedy solution.
    %   ypea.AS is a short name.
    %
    %   Settings
    %   beta           Heuristic weight (default 5, the best value of the 1996 paper).
    %   rho            Evaporation rate (default 0.5).
    %   elitist        Empty (default), a positive integer e, or "n" (e = the
    %                  number of choices per ant, the book).
    %   rank           Empty (default) or an integer w >= 2 (the book uses w = 6
    %                  with rho 0.1).
    %   deposit_scale  Q (default 1, the book. The 1996 paper used 100 with a
    %                  small constant tau0).
    %   alpha (default 1), heuristic, pheromone, tour, order, tau0 and pop_size
    %   (default: the number of choices per ant), see ypea.internal.AntColony,
    %   and the common settings of ypea.Algorithm.
    %
    %   References: M. Dorigo, V. Maniezzo and A. Colorni, "Ant System:
    %   optimization by a colony of cooperating agents", IEEE Transactions on
    %   Systems, Man, and Cybernetics B 26(1), 1996, 29 to 41. M. Dorigo and
    %   T. Stutzle, "Ant Colony Optimization", MIT Press, 2004, Chapter 3.

    properties (Constant)
        name = "Ant System"
        short_name = "AS"
    end

    properties
        elitist = []
        rank = []
        deposit_scale = 1
    end

    methods
        function obj = AntSystem(varargin)
            obj@ypea.internal.AntColony(varargin{:});
        end

        function validate(obj)
            validate@ypea.internal.AntColony(obj);
            check = @ypea.internal.check;
            e = obj.elitist;
            check(isempty(e) || ((isstring(e) || ischar(e)) && string(e) == "n") || ypea.internal.is_int(e, 1), ...
                "elitist must be empty, a positive integer or ""n"".");
            check(isempty(obj.rank) || ypea.internal.is_int(obj.rank, 2), "rank must be empty or an integer >= 2.");
            check(isempty(e) || isempty(obj.rank), "use elitist or rank, not both.");
            check(ypea.internal.is_real(obj.deposit_scale, 0) && obj.deposit_scale > 0, "deposit_scale must be positive.");
        end
    end

    methods (Access = protected)
        function init_defaults(obj)
            init_defaults@ypea.internal.AntColony(obj);
            obj.beta = 5;
            obj.rho = 0.5;
        end

        function e = elite_weight(obj)
            if isstring(obj.elitist) || ischar(obj.elitist)
                e = obj.cons.steps;
            else
                e = obj.elitist;
            end
        end

        function t = start_trail(obj, q)
            if ~isempty(obj.rank)
                t = 0.5 * obj.rank * (obj.rank - 1) * q / obj.rho;
            elseif ~isempty(obj.elitist)
                t = (obj.elite_weight() + obj.ants) * q / obj.rho;
            else
                t = obj.ants * q;
            end
            t = obj.deposit_scale * t;
        end

        function iterate(obj)
            pop = obj.colony();
            q = obj.deposit_scale * obj.quality(pop);
            qb = obj.deposit_scale * obj.best_quality();
            obj.evaporate();
            if ~isempty(obj.rank)
                order_ = obj.argsort(pop);
                top = order_(1:min(obj.rank - 1, numel(order_)));
                obj.deposit(pop.rows(top), (obj.rank - 1 - (0:numel(top) - 1)') .* q(top));
                obj.deposit(obj.best, obj.rank * qb);
            else
                obj.deposit(pop, q);
                if ~isempty(obj.elitist)
                    obj.deposit(obj.best, obj.elite_weight() * qb);
                end
            end
            obj.pop = pop;
        end
    end
end
