classdef MOPSO < ypea.Algorithm
    %MOPSO Multi-Objective Particle Swarm Optimization of Coello Coello, Pulido and Lechuga (2004).
    %   The swarm keeps a repository of the non-dominated positions found, at
    %   most repository_size of them, located in an adaptive grid of
    %   hypercubes in objective space. Each iteration:
    %
    %   1. Each particle takes a leader from the repository: a hypercube is
    %      chosen by roulette, with fitness 10 divided by the number of
    %      members in it (so sparse regions are preferred), and then a member
    %      of that hypercube at random.
    %   2. v = w v + c1 r1 (pbest - x) + c2 r2 (leader - x) and x = x + v, with
    %      r1 and r2 uniform in [0, 1] for each component. A component that
    %      leaves [0, 1] is set to the bound and its velocity is reversed.
    %   3. Mutation: with probability p = (1 - t) ^ (5 / mutation_decay),
    %      where t is the share of the run used, one random component of a
    %      particle is redrawn uniformly within p of its value (clipped to
    %      [0, 1]). So every particle mutates over the full range at the
    %      start, and mutation fades out over the run.
    %   4. The particles are evaluated and the repository is updated: the
    %      non-dominated positions of the repository and the swarm are kept.
    %      When there are more than repository_size, a random member of the
    %      most crowded hypercube is removed, and the grid is computed again,
    %      until they fit.
    %   5. A particle's best position is replaced when the new position
    %      dominates it, kept when it dominates the new one, and otherwise
    %      replaced with probability 1/2.
    %
    %   Settings
    %   pop_size         Number of particles (default 100).
    %   w                Inertia weight (default 0.7, chosen on benchmark
    %                    tests). The paper uses 0.4.
    %   c1, c2           Acceleration toward the particle's best position and
    %                    toward its leader (default 1 and 1, which gives the
    %                    paper's update).
    %   repository_size  The largest size of the leader repository (default 100).
    %   divisions        Number of grid divisions per objective (default 30).
    %   mutation_decay   Sets how fast mutation fades, through the exponent
    %                    5 / mutation_decay (default 0.5). 0 turns mutation off.
    %   max_archive      The largest size of Result.front. Empty (the default)
    %                    keeps every non-dominated solution.
    %
    %   The repository guides the swarm only. The front of the run
    %   (Result.front) is the exact archive of every non-dominated solution
    %   found, kept apart from it.
    %
    %   Constraints use the problem's rule, constrained domination by default
    %   (the paper's rule).
    %
    %   Reference: C. A. Coello Coello, G. T. Pulido and M. S. Lechuga (2004),
    %   Handling multiple objectives with particle swarm optimization, IEEE
    %   Transactions on Evolutionary Computation 8(3), 256 to 279.

    properties (Constant)
        name = "Multi-Objective Particle Swarm Optimization"
        short_name = "MOPSO"
    end

    properties
        w = 0.7
        c1 = 1
        c2 = 1
        repository_size = 100
        divisions = 30
        mutation_decay = 0.5
        max_archive = []
    end

    properties (SetAccess = protected, Transient)
        velocity = []    % velocity of each particle (n x d)
        pbest = []       % best position of each particle, a ypea.Population
        repository = []  % the leaders, a ypea.Population
    end

    methods
        function obj = MOPSO(varargin)
            obj@ypea.Algorithm(varargin{:});
            obj.objectives = "multi";
        end

        function validate(obj)
            validate@ypea.Algorithm(obj);
            check = @ypea.internal.check;
            check(ypea.internal.is_real(obj.w, 0), "w must be nonnegative");
            check(ypea.internal.is_real(obj.c1, 0) && ypea.internal.is_real(obj.c2, 0), ...
                "c1 and c2 must be nonnegative");
            check(ypea.internal.is_int(obj.repository_size, 1), "repository_size must be a positive integer");
            check(ypea.internal.is_int(obj.divisions, 1), "divisions must be a positive integer");
            check(ypea.internal.is_real(obj.mutation_decay, 0), "mutation_decay must be nonnegative");
        end
    end

    methods (Static)
        function [index, counts] = hypercubes(F, divisions)
            %HYPERCUBES The hypercube of each row of F (n x m) in an adaptive grid, and the counts.
            %   Each objective's range in F is split into divisions equal parts.
            %   Returns the index (from 1) of each row's hypercube among the
            %   occupied ones, sorted, and the number of rows in each occupied
            %   hypercube, both columns. Non-finite values go to the last part, and
            %   an objective with no range puts every row in its first part.
            F = double(F);
            fin = isfinite(F);
            low = F;
            low(~fin) = Inf;
            high = F;
            high(~fin) = -Inf;
            lo = min(low, [], 1);
            span = max(high, [], 1) - lo;
            ok = isfinite(span) & span > 0;
            span(~ok) = 1;
            cell_ = floor((F - lo) ./ span * divisions);
            cell_(~ok & true(size(F))) = 0;
            cell_(~fin) = divisions - 1;
            cell_ = min(max(cell_, 0), divisions - 1);
            [~, ~, index] = unique(cell_, "rows");
            index = index(:);
            counts = accumarray(index, 1);
        end

        function p = leader_probabilities(counts)
            %LEADER_PROBABILITIES Roulette probabilities of the occupied hypercubes:
            %   fitness 10 / count, normalized. (The paper's x = 10 cancels out, so
            %   any x > 1 gives the same probabilities.)
            fit = 10 ./ double(counts(:));
            p = fit / sum(fit);
        end

        function rows = select_leaders(index, counts, n, rng)
            %SELECT_LEADERS Rows (from 1) of n leaders in a repository whose members lie
            %   in the hypercubes index (from hypercubes): a hypercube by roulette
            %   (leader_probabilities), then one of its members uniformly at random.
            counts = counts(:);
            cube = rng.choice(numel(counts), [n, 1], ypea.MOPSO.leader_probabilities(counts));
            [~, order] = sort(index(:));  % stable: members grouped by hypercube
            start = [0; cumsum(counts(1:end - 1))];
            rows = order(start(cube) + rng.integers(0, counts(cube), n, 1) + 1);
        end

        function p = mutation_probability(t, rate)
            %MUTATION_PROBABILITY The mutation probability and range (1 - t) ^ (5 / rate)
            %   when a share t of the run is used (Fig. 5 of the paper), and 0 when
            %   rate is 0.
            if rate > 0
                p = (1 - t) ^ (5 / rate);
            else
                p = 0;
            end
        end

        function X = mutate(X, p, rng)
            %MUTATE The mutation of Fig. 5 of the paper on codes in [0, 1]: with
            %   probability p a row gets one random component redrawn uniformly
            %   within p of its value (clipped to [0, 1]).
            [n, d] = size(X);
            flip = rng.random(n, 1) < p;
            dim = rng.index(d, n, 1);
            u = rng.random(n, 1);
            rows = find(flip);
            where = sub2ind([n, d], rows, dim(rows));
            x = X(where);
            lo = max(x - p, 0);
            hi = min(x + p, 1);
            X(where) = lo + u(rows) .* (hi - lo);
        end
    end

    methods (Access = protected)
        function initialize(obj)
            obj.pop = obj.initial_population();
            obj.velocity = zeros(size(obj.pop.X));
            obj.pbest = obj.pop;
            obj.repository = [];
            obj.repository = obj.update_repository(obj.pop);
        end

        function [index, counts] = cubes(obj, rep)
            [index, counts] = ypea.MOPSO.hypercubes(obj.problem.comparator.sign .* rep.F, obj.divisions);
        end

        function rep = update_repository(obj, new)
            if isempty(obj.repository)
                rep = new;
            else
                rep = ypea.Population.concat(obj.repository, new);
            end
            rep = rep.rows(obj.nondominated_sort(rep) == 0);
            % equal objective values and violation: keep the first copy only
            [~, first] = unique([rep.F, rep.V], "rows");
            rep = rep.rows(sort(first));
            while length(rep) > obj.repository_size
                [index, counts] = obj.cubes(rep);
                crowded = find(counts == max(counts));  % ties are common, pick one at random
                cube = crowded(obj.rng.index(numel(crowded), 1, 1));
                members = find(index == cube);
                drop = members(obj.rng.index(numel(members), 1, 1));
                keep = true(length(rep), 1);
                keep(drop) = false;
                rep = rep.rows(keep);
            end
        end

        function iterate(obj)
            X = obj.pop.X;
            V = obj.velocity;
            rep = obj.repository;
            [n, d] = size(X);
            [index, counts] = obj.cubes(rep);
            leader = rep.X(ypea.MOPSO.select_leaders(index, counts, n, obj.rng), :);
            r1 = obj.rng.random(n, d);
            r2 = obj.rng.random(n, d);
            V = obj.w * V + obj.c1 * r1 .* (obj.pbest.X - X) + obj.c2 * r2 .* (leader - X);
            X = X + V;
            out = (X < 0) | (X > 1);
            V(out) = -V(out);
            X = min(max(X, 0), 1);
            X = ypea.MOPSO.mutate(X, ypea.MOPSO.mutation_probability(obj.progress(), obj.mutation_decay), obj.rng);
            obj.velocity = V;
            obj.pop = obj.evaluate(X);
            obj.repository = obj.update_repository(obj.pop);
            better = obj.dominates(obj.pop, obj.pbest);
            worse = obj.dominates(obj.pbest, obj.pop);
            coin = obj.rng.random(n, 1) < 0.5;
            obj.pbest = obj.pbest.replace(better | (~worse & coin), obj.pop);
        end
    end
end
