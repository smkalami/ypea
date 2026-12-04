classdef NSGAIII < ypea.internal.NSGACore
    %NSGAIII Reference-point-based Non-dominated Sorting Genetic Algorithm III for many objectives.
    %   NSGA-II with a different way to cut the last front and no
    %   tournament. Each iteration makes pop_size children from parents
    %   picked at random, crossed and mutated. Parents and children are
    %   merged and sorted into non-dominated fronts, and the best fronts fill
    %   S_t until it holds at least N solutions. When S_t has more, the
    %   members of S_t are normalized, each is associated with its nearest
    %   reference line, and the free places go one at a time to the least
    %   crowded reference points (niching).
    %
    %   Objectives are normalized as in Algorithm 2 of the paper, with the
    %   ideal and extreme points kept over the run (feasible solutions only,
    %   once one exists).
    %
    %   Settings
    %   divisions    The number of divisions p of each objective for the
    %                reference points of Das and Dennis:
    %                nchoosek(m + p - 1, p) points. A pair [p_boundary,
    %                p_inside] gives two layers, the inside one shrunk by half
    %                toward the center, as the paper does for many
    %                objectives. Empty (the default) picks them from the
    %                number of objectives m: 99 for 2, 12 for 3, 8 for 4, 6
    %                for 5, [3 2] for 6 to 10 and [2 1] for more (Table I of
    %                the paper where it has a value).
    %   pop_size     Population size N. Empty (the default) gives the
    %                smallest multiple of 4 at least as large as the number
    %                of reference points, as in Table I of the paper.
    %   crossover    Empty (the default) is ypea.operators.SBX(eta=30,
    %                prob=1), the setting of Table II.
    %   mutation     Empty (the default) is
    %                ypea.operators.PolynomialMutation(eta=20) with
    %                probability 1/n.
    %   space, operators, max_archive  As in ypea.NSGAII.
    %   and the common settings of ypea.Algorithm.
    %
    %   Constraints use the problem's rule, constrained domination by
    %   default. This is not the constrained NSGA-III of part II of the paper.
    %
    %   Example:
    %       result = ypea.NSGAIII(max_iter=400).solve(problem, seed=1);
    %
    %   Reference: K. Deb and H. Jain, "An evolutionary many-objective
    %   optimization algorithm using reference-point-based nondominated
    %   sorting approach, part I: solving problems with box constraints",
    %   IEEE Transactions on Evolutionary Computation 18(4), 577 to 601, 2014.

    properties (Constant)
        name = "Non-dominated Sorting Genetic Algorithm III"
        short_name = "NSGA-III"
    end

    properties
        divisions = []
    end

    properties (Dependent)
        ref_points  % the reference points of the current run, H x m
    end

    properties (Access = protected, Transient)
        ref = []
        ideal = []
        extremes = []
    end

    methods
        function obj = NSGAIII(varargin)
            obj@ypea.internal.NSGACore(varargin{:});
        end

        function validate(obj)
            validate@ypea.internal.NSGACore(obj);
            d = obj.divisions;
            ok = isempty(d) || (isnumeric(d) && isvector(d) && numel(d) <= 2);
            for k = 1:numel(d)
                ok = ok && ypea.internal.is_int(d(k), 1);
            end
            ypea.internal.check(ok, "divisions must be a positive integer, a pair of them, or empty");
        end

        function v = get.ref_points(obj)
            v = obj.ref;
        end
    end

    methods (Access = protected)
        function init_defaults(obj)
            init_defaults@ypea.internal.NSGACore(obj);
            obj.pop_size = [];
            obj.auto_pop_size = true;
        end

        function [cx, mut] = default_operators(obj) %#ok<MANU>
            cx = ypea.operators.SBX(eta=30, prob=1);
            mut = ypea.operators.PolynomialMutation(eta=20);
        end

        function initialize(obj)
            obj.ref = ypea.nsga.reference_points(obj.problem.n_obj, obj.divisions);
            obj.ideal = [];
            obj.extremes = [];
            initialize@ypea.internal.NSGACore(obj);
        end

        function n_ = population_size(obj)
            if isempty(obj.pop_size)
                n_ = 4 * ceil(size(obj.ref, 1) / 4);
            else
                n_ = obj.pop_size;
            end
        end

        function idx = select_parents(obj, k)
            idx = obj.rng.index(length(obj.pop), k, 1);
        end

        function survive(obj, merged)
            n_ = obj.n;
            rank = obj.nondominated_sort(merged);
            sorted_rank = sort(rank, 1);
            last = sorted_rank(n_);
            s = find(rank <= last);
            f = obj.problem.comparator.sign .* merged.F(s, :);  % every objective to be minimized
            [fn, obj.ideal, obj.extremes] = ypea.nsga.normalize(f, obj.ideal, obj.extremes, rank(s) == 0, ...
                merged.V(s) <= 0);
            if numel(s) > n_
                [pi_, dist] = ypea.nsga.associate(fn, obj.ref);
                before = rank(s) < last;
                rho = accumarray(pi_(before), 1, [size(obj.ref, 1), 1]);
                picked = ypea.nsga.niching(n_ - sum(before), pi_, dist, ~before, rho, obj.rng);
                s = [s(before); s(picked)];
            end
            obj.pop = merged.rows(s);
        end
    end
end
