classdef ILS < ypea.internal.LocalSearch
    %ILS Iterated local search (Lourenco, Martin and Stutzle 2003).
    %   Each iteration perturbs the current local optimum with strength
    %   random moves, runs a local search from the result to a new local
    %   optimum (hill climbing over all move kinds, first or best
    %   improvement, halving the Real step down to step_min), and keeps the
    %   new local optimum by the acceptance rule:
    %   "better"       Only when it is better than the current one.
    %   "restart"      (default) As "better", and after restart_after
    %                  iterations without a new best solution, the search
    %                  starts again from a random solution.
    %   "random_walk"  Always.
    %   "lsmc"         When it is better, otherwise with probability
    %                  exp(-d / temperature), where d is how much worse it is
    %                  relative to the current value (as in simulated annealing
    %                  at a fixed temperature). When either solution is
    %                  infeasible, only a better one is kept.
    %
    %   Settings
    %   strength        Random moves per perturbation (default 3).
    %   perturbation    "random" (default, moves of any kind, each touching
    %                   different elements) or "double_bridge" (permutations
    %                   are cut into four parts A B C D and rejoined as A C B D,
    %                   the classic TSP kick. Other variables get random moves).
    %   acceptance      "restart" (default), "better", "random_walk" or "lsmc".
    %   restart_after   Iterations without a new best before a restart (default 100).
    %   temperature     Relative temperature of "lsmc" (default 0.01).
    %   improvement     "first" (default) or "best" improvement in the local search.
    %   batch, candidate_size, moves, real_moves, step, step_min  As in ypea.HillClimbing.
    %   and the common settings of ypea.Algorithm (pop_size is 1).
    %
    %   Reference: H. R. Lourenco, O. C. Martin and T. Stutzle, "Iterated
    %   local search", in Handbook of Metaheuristics, 2003, 321 to 353.

    properties (Constant)
        name = "Iterated Local Search"
        short_name = "ILS"
    end

    properties
        strength = 3
        perturbation = "random"
        acceptance = "restart"
        restart_after = 100
        temperature = 0.01
        improvement = "first"
        batch = 10
        step_min = 1e-8
    end

    properties (Access = protected, Transient)
        stall = 0
    end

    methods
        function obj = ILS(varargin)
            obj@ypea.internal.LocalSearch(varargin{:});
        end

        function validate(obj)
            validate@ypea.internal.LocalSearch(obj);
            check = @ypea.internal.check;
            check(ypea.internal.is_int(obj.strength, 1), "strength must be a positive integer.");
            check(any(string(obj.perturbation) == ["random", "double_bridge"]), ...
                "perturbation must be ""random"" or ""double_bridge"".");
            check(any(string(obj.acceptance) == ["restart", "better", "random_walk", "lsmc"]), ...
                "acceptance must be ""restart"", ""better"", ""random_walk"" or ""lsmc"".");
            check(ypea.internal.is_int(obj.restart_after, 1), "restart_after must be a positive integer.");
            check(ypea.internal.is_real(obj.temperature, 0) && obj.temperature > 0, "temperature must be positive.");
            check(any(string(obj.improvement) == ["first", "best"]), "improvement must be ""first"" or ""best"".");
            check(ypea.internal.is_int(obj.batch, 1), "batch must be a positive integer.");
            check(ypea.internal.is_real(obj.step_min, 0) && obj.step_min > 0 && obj.step_min <= obj.step, ...
                "step_min must be in (0, step].");
        end

        function code = perturb(obj, code)
            %PERTURB The perturbed code of the current run (for tests and inspection).
            rest = obj.strength;
            if obj.perturbation == "double_bridge"
                a = 0;
                for v = 1:numel(obj.problem.vars)
                    var = obj.problem.vars{v};
                    if isa(var, "ypea.Permutation") && var.n >= 4
                        n = var.n;
                        for r = 1:var.rows
                            lo = a + (r - 1) * n;
                            [~, perm] = sort(code(lo + 1:lo + n), 2);
                            cuts = obj.rng.permutation(n - 1);
                            cuts = sort(cuts(1:3));
                            i = cuts(1);
                            j = cuts(2);
                            k = cuts(3);
                            new = [perm(1:i), perm(j + 1:k), perm(i + 1:j), perm(k + 1:end)];
                            code(lo + 1:lo + n) = var.encode_row_block(new);
                        end
                    end
                    a = a + var.code_size;
                end
                if all(cellfun(@(x) isa(x, "ypea.Permutation"), obj.problem.vars))
                    rest = 0;
                end
            end
            if rest > 0
                code = obj.nb.random_moves(code, rest, obj.rng, true);
            end
        end
    end

    methods (Access = protected)
        function check_problem(obj, problem)
            check_problem@ypea.internal.LocalSearch(obj, problem);
            if obj.perturbation == "double_bridge"
                ypea.internal.check(any(cellfun(@(v) isa(v, "ypea.Permutation") && v.n >= 4, problem.vars)), ...
                    "double_bridge needs a Permutation variable with at least 4 items.");
            end
        end

        function initialize(obj)
            initialize@ypea.internal.LocalSearch(obj);
            obj.stall = 0;
            obj.pop = obj.ils_descend(obj.pop);
        end

        function pop = ils_descend(obj, pop)
            pop = obj.descend(pop, string(obj.improvement), obj.batch);
        end

        function tf = accept(obj, trial)
            tf = true;
            if obj.better(trial, obj.pop) || obj.acceptance == "random_walk"
                return
            end
            tf = false;
            if obj.acceptance ~= "lsmc" || ~(isfinite(trial.V(1)) && trial.V(1) <= 0 && obj.pop.V(1) <= 0)
                return
            end
            cur = obj.min_keys(obj.pop);
            new = obj.min_keys(trial);
            if ~(isfinite(cur) && isfinite(new))
                return
            end
            d = (new - cur) / max(abs(cur), 1e-12);
            tf = obj.rng.random() < exp(-d / obj.temperature);
        end

        function iterate(obj)
            before = obj.best;  % the evaluations below update the best
            if obj.lost()  % a non-finite current solution tells nothing about its neighbors: start elsewhere
                obj.restarts = obj.restarts + 1;
                trial = obj.random_population(1);
            else
                trial = obj.evaluate(obj.perturb(obj.pop.X(1, :)));
            end
            trial = obj.ils_descend(trial);
            if obj.lost() || obj.accept(trial)
                obj.pop = trial;
            end
            if obj.better(obj.best, before)
                obj.stall = 0;
            else
                obj.stall = obj.stall + 1;
            end
            if obj.acceptance == "restart" && obj.stall >= obj.restart_after && ~obj.stopped()
                obj.restarts = obj.restarts + 1;
                obj.stall = 0;
                obj.pop = obj.ils_descend(obj.random_population(1));
            end
        end
    end
end
