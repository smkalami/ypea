classdef TabuSearch < ypea.internal.LocalSearch
    %TABUSEARCH Tabu search with short-term memory (Glover 1989, Glover and Laguna 1997).
    %   Each iteration evaluates the candidate list (the whole neighborhood
    %   when it has at most candidate_size moves, otherwise a random sample
    %   of that size) and moves to the best candidate that is not tabu, even
    %   when it is worse than the current solution. A made move makes its
    %   attributes tabu for tenure iterations, so the search does not undo
    %   it: an item cannot go back to the position it left, a component
    %   cannot go back to its old value, and so on (see
    %   ypea.neighborhoods.Neighborhood). A tabu move is allowed when it
    %   gives a solution better than the best so far (aspiration). When
    %   every candidate is tabu, the one whose tabu status ends first is
    %   taken.
    %
    %   Real variables use a fixed step (coordinate moves by default), so
    %   the search works at the resolution of step. ypea.TS is a short name.
    %
    %   Settings
    %   tenure          How long a move stays tabu, in iterations: an integer,
    %                   a pair [low high] for a tenure drawn at random each
    %                   iteration (default [7 20]), or "sqrt" for a random
    %                   tenure between 0.5 sqrt(n) and 2 sqrt(n), where n is
    %                   the number of elements (items or components). It is
    %                   capped below the size of the neighborhood.
    %   tabu_rule       "either" (default, a move is tabu when any of its
    %                   attributes is tabu, for example either swapped item
    %                   going back) or "both" (all of them).
    %   inversion_attribute  For permutations, what an inversion makes tabu:
    %                   "edges" (default, the two removed edges coming back, as
    %                   for 2-opt on a tour) or "positions" (the end items going back).
    %   aspiration      Allow a tabu move that beats the best so far (default true).
    %   step            The fixed Real step as a fraction of each range (default 0.01).
    %   candidate_size, moves, real_moves  As in ypea.HillClimbing (default
    %                   1000, all kinds, "coordinate").
    %   and the common settings of ypea.Algorithm (pop_size is 1).
    %
    %   References: F. Glover, "Tabu search, Part I", ORSA Journal on
    %   Computing 1(3), 1989, 190 to 206. F. Glover and M. Laguna, "Tabu
    %   Search", Kluwer, 1997.

    properties (Constant)
        name = "Tabu Search"
        short_name = "TS"
    end

    properties
        tenure = [7 20]
        tabu_rule = "either"
        inversion_attribute = "edges"
        aspiration = true
    end

    properties (Access = protected, Transient)
        memory = []     % containers.Map: attribute -> last iteration in which it is tabu
        tenure_range = []
    end

    methods
        function obj = TabuSearch(varargin)
            obj@ypea.internal.LocalSearch(varargin{:});
        end

        function validate(obj)
            validate@ypea.internal.LocalSearch(obj);
            check = @ypea.internal.check;
            t = obj.tenure;
            ok = ypea.internal.is_int(t, 1) || (isstring(t) || ischar(t)) && string(t) == "sqrt" ...
                || (isnumeric(t) && numel(t) == 2 && all(arrayfun(@(v) ypea.internal.is_int(v, 1), t)) && t(1) <= t(2));
            check(ok, "tenure must be a positive integer, a pair [low high] of positive integers, or ""sqrt"".");
            check(any(string(obj.tabu_rule) == ["either", "both"]), "tabu_rule must be ""either"" or ""both"".");
            check(any(string(obj.inversion_attribute) == ["edges", "positions"]), ...
                "inversion_attribute must be ""edges"" or ""positions"".");
            check(islogical(obj.aspiration) && isscalar(obj.aspiration), "aspiration must be true or false.");
        end
    end

    methods (Access = protected)
        function init_defaults(obj)
            init_defaults@ypea.internal.LocalSearch(obj);
            obj.step = 0.01;
        end

        function nb = make_neighborhood(obj, problem, ~)
            nb = make_neighborhood@ypea.internal.LocalSearch(obj, problem, obj.inversion_attribute);
        end

        function initialize(obj)
            initialize@ypea.internal.LocalSearch(obj);
            obj.memory = containers.Map("KeyType", "double", "ValueType", "double");
            t = obj.tenure;
            if isstring(t) || ischar(t)
                n = 0;
                for v = 1:numel(obj.nb.parts)
                    n = n + obj.nb.parts{v}.row_size * obj.nb.parts{v}.rows;
                end
                t = [max(1, ypea.internal.round_even(0.5 * sqrt(n))), max(1, ypea.internal.round_even(2 * sqrt(n)))];
            end
            if isscalar(t)
                t = [t t];
            end
            obj.tenure_range = double(t);
        end

        function t = draw_tenure(obj, size_)
            lo = obj.tenure_range(1);
            hi = obj.tenure_range(2);
            if lo == hi
                t = lo;
            else
                t = lo + obj.rng.integers(0, hi - lo + 1);
            end
            t = min(t, max(size_ - 1, 1));
        end

        function iterate(obj)
            if obj.lost()  % a non-finite current solution tells nothing about its neighbors: start elsewhere
                obj.restarts = obj.restarts + 1;
                obj.pop = obj.random_population(1);
                return
            end
            code = obj.pop.X(1, :);
            values = obj.nb.values(code);
            [cand, codes] = obj.nb.candidates(code, values, obj.candidate_size, obj.rng);
            if isempty(cand.g)  % nothing to move: start again elsewhere
                obj.restarts = obj.restarts + 1;
                obj.pop = obj.random_population(1);
                return
            end
            best_ = obj.best;  % the evaluation below updates the best
            trial = obj.evaluate(codes);
            [made, checked] = obj.nb.attributes(values, cand);
            until = -ones(size(checked));
            has = checked >= 0;
            if obj.memory.Count > 0 && any(has(:))
                keys_ = num2cell(checked(has));
                known = isKey(obj.memory, keys_);
                found = -ones(numel(keys_), 1);
                found(known) = cell2mat(values_of(obj.memory, keys_(known)));
                until(has) = found;
            end
            active = has & (until >= obj.iter);
            if obj.tabu_rule == "either"
                tabu = any(active, 2);
            else
                tabu = any(has, 2) & all(active | ~has, 2);
            end
            if obj.aspiration
                tabu = tabu & ~obj.better(trial, best_);
            end
            order = obj.argsort(trial);
            free = order(~tabu(order));
            if ~isempty(free)
                i = free(1);
            else  % all tabu: the one whose tabu status ends first
                if obj.tabu_rule == "either"
                    u = until;
                    u(~has) = -1;
                    ends = max(u, [], 2);
                else
                    u = until;
                    u(~active) = intmax("int64");
                    ends = min(u, [], 2);
                end
                [~, m] = min(ends(order), [], 1);
                i = order(m);
            end
            obj.pop = trial.rows(i);
            count = obj.nb.count(values);
            if ~isfinite(count)
                count = double(intmax("int64"));
            end
            t = obj.draw_tenure(count);
            for a = made(i, made(i, :) >= 0)
                obj.memory(a) = obj.iter + t;
            end
        end
    end
end

function v = values_of(map, keys_)
v = values(map, keys_);
end
