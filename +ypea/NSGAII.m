classdef NSGAII < ypea.internal.NSGACore
    %NSGAII Non-dominated Sorting Genetic Algorithm II for several objectives.
    %   Each iteration makes pop_size children: parents are chosen by binary
    %   tournaments on the crowded comparison (the lower front wins, then the
    %   larger crowding distance), each pair is crossed, and every child is
    %   mutated. Parents and children are merged and sorted into
    %   non-dominated fronts. The best fronts fill the next population, and
    %   the last front that does not fit whole is cut by crowding distance,
    %   the largest first.
    %
    %   Constraints use constrained domination (Deb et al. 2002, Section VI):
    %   a feasible solution dominates an infeasible one, and of two infeasible
    %   ones the smaller violation dominates (with exactly equal violations,
    %   Pareto dominance decides). The sort and the tournaments both use it.
    %
    %   Settings
    %   pop_size     Population size N (default 100). Each iteration makes N
    %                children.
    %   crossover    A ypea.operators.Crossover on the [0, 1] codes, or a
    %                native one with space="native". Empty (the default) is
    %                simulated binary crossover with the paper's settings,
    %                ypea.operators.SBX(eta=20, prob=0.9).
    %   mutation     A ypea.operators.Mutation on the [0, 1] codes, or a
    %                native one with space="native". Empty (the default) is
    %                polynomial mutation with the paper's settings,
    %                ypea.operators.PolynomialMutation(eta=20), which changes
    %                each of the n codes with probability 1/n.
    %   space        "auto" (the default) chooses "native" when every variable
    %                is a permutation, selection or partition type, or when
    %                the operator settings ask for it, and "encoded"
    %                otherwise. "encoded" applies crossover and mutation to
    %                the [0, 1] codes. "native" applies the native operators
    %                of each variable type. Real variables keep SBX and
    %                polynomial mutation, so a problem with only Real
    %                variables runs exactly as with "encoded".
    %   operators    Native operators per variable name, as in ypea.GA (needs
    %                space="native" or "auto").
    %   max_archive  Largest size of result.front. Empty (the default) keeps
    %                every non-dominated solution. When there are more, the
    %                most crowded ones are dropped.
    %   and the common settings of ypea.Algorithm.
    %
    %   Example:
    %       result = ypea.NSGAII(max_nfe=10000).solve(problem, seed=1);
    %
    %   Reference: K. Deb, A. Pratap, S. Agarwal and T. Meyarivan, "A fast and
    %   elitist multiobjective genetic algorithm: NSGA-II", IEEE Transactions
    %   on Evolutionary Computation 6(2), 182 to 197, 2002.

    properties (Constant)
        name = "Non-dominated Sorting Genetic Algorithm II"
        short_name = "NSGA-II"
    end

    methods
        function obj = NSGAII(varargin)
            obj@ypea.internal.NSGACore(varargin{:});
        end
    end
end
