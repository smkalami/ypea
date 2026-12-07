classdef Evaluator < handle
    %EVALUATOR Evaluates batches of codes for one run.
    %   Contracts:
    %   - The returned Population always has as many rows as X. Rows past
    %     the max_nfe budget are not evaluated: they get the worst value and
    %     infinite violation, so they never win a comparison. stop_reason is
    %     then set.
    %   - With one objective, the best solution so far is updated after
    %     every single evaluation, and every improvement is recorded in the
    %     trace as (nfe, objective value, violation). The best feasible
    %     solution is tracked the same way, in its own trace.
    %   - With several objectives, archive holds every non-dominated
    %     solution found so far, updated as if after every single evaluation
    %     (see update_archive). Each solution that enters it is recorded in
    %     the trace as (nfe, objective values, violation), and trace_removed
    %     holds the NFE at which it left the archive, or -1.
    %   - With keep_evaluations, every evaluated batch is logged. Rows past
    %     the budget are not.

    properties (Constant)
        SCALING_SAMPLE = 20  % fewest solutions the scales of the constraints are taken from
        % a largest first violation below this counts as none, so a constraint that the first
        % solutions miss only by rounding does not get a tiny scale (and a huge weight) for the run
        MIN_SCALE = 1e-9
    end

    properties
        rng = []  % the run's ypea.Rng (draws the scaling sample)
        parallel = false  % evaluate the solutions of a batch with parfor
    end

    properties (Hidden)
        source = []  % ask and tell: a ypea.AskTell that answers each batch instead of the objective
    end

    properties (SetAccess = private)
        problem
        cmp
        n_obj
        max_nfe
        target
        max_archive
        nfe = 0
        best = []           % ypea.Population of one row (one objective)
        best_feasible = []  % ypea.Population of one row (one objective)
        archive = []        % ypea.Population (several objectives)
        trace_nfe = zeros(0, 1)
        trace_f = zeros(0, 1)
        trace_v = zeros(0, 1)
        trace_removed = zeros(0, 1)
        feasible_trace_nfe = zeros(0, 1)
        feasible_trace_f = zeros(0, 1)
        log = []            % cell of {X, F, V} batches, or [] when not kept
        stop_reason = ""
        constrained = false  % true when the objective returns constraint values
        constraint_scale = []
        outputs = []        % number of objective outputs, known after the first evaluation
    end

    properties (Access = private)
        parts               % true when the constraints are scaled
        best_keys = []      % [primary, secondary] keys of the best
        feasible_key = []   % objective key of the best feasible solution
        archive_ids = zeros(0, 1)  % trace index of each archive member
    end

    methods
        function obj = Evaluator(problem, max_nfe, target, max_archive, keep_evaluations)
            obj.problem = problem;
            obj.cmp = problem.comparator;
            obj.n_obj = problem.n_obj;
            obj.trace_f = zeros(0, obj.n_obj);
            obj.max_nfe = max_nfe;
            obj.target = target;
            obj.max_archive = max_archive;
            if keep_evaluations
                obj.log = {};
            end
            scaling = problem.constraint_scaling;
            obj.parts = ~(islogical(scaling) && ~scaling);
            if ~islogical(scaling)
                obj.constraint_scale = scaling;
            end
            obj.outputs = problem.outputs;
        end

        function pop = evaluate(obj, X)
            %EVALUATE Evaluate codes X (n x d), clipped to [0, 1] (NaN stays NaN).
            X = double(X);
            X(X < 0) = 0;
            X(X > 1) = 1;
            n = size(X, 1);
            F = repmat(obj.cmp.worst_value(), n, 1);
            V = Inf(n, 1);
            if isempty(obj.max_nfe)
                m = n;
            else
                m = max(0, min(n, obj.max_nfe - obj.nfe));
            end
            if m > 0
                Xm = X(1:m, :);
                [f, v] = obj.evaluate_codes(Xm);
                sample = {};
                if obj.parts && isempty(obj.constraint_scale) && size(v, 2) > 0
                    sample = obj.scaling_sample(m, size(v, 2));
                    if isempty(sample)
                        obj.constraint_scale = ypea.internal.Evaluator.scales(v);
                    else
                        obj.constraint_scale = ypea.internal.Evaluator.scales([v; sample{3}]);
                    end
                end
                [F(1:m, :), V(1:m)] = obj.accept(Xm, f, obj.reduce(v));
                if ~isempty(sample)
                    obj.accept(sample{1}, sample{2}, obj.reduce(sample{3}));
                end
            end
            if ~isempty(obj.max_nfe) && obj.nfe >= obj.max_nfe && obj.stop_reason == ""
                obj.stop_reason = "max_nfe";
            end
            pop = ypea.Population(X, F, V);
        end

        function set_stop_reason(obj, reason)
            obj.stop_reason = reason;
        end

        function set_max_nfe(obj, n)
            % a stage of a Sequence or a memetic local search runs on part of the budget
            obj.max_nfe = n;
        end
    end

    methods (Access = private)
        function [F, V] = accept(obj, X, f, v)
            % record evaluated rows: clean the values, track the best, log, count
            % NaN, Inf and -Inf all count as the worst value (-Inf would otherwise win a minimization)
            F = f;
            V = v;
            V(isnan(V)) = Inf;
            if obj.n_obj == 1
                F(~isfinite(F)) = obj.cmp.worst_value();
                obj.update_best(X, F, V);
                obj.update_feasible(X, F, V);
            else  % a row with any non-finite objective is the worst in every objective
                bad = ~all(isfinite(F), 2);
                F(bad, :) = repmat(obj.cmp.worst_value(), sum(bad), 1);
                obj.update_archive(X, F, V);
            end
            if iscell(obj.log)
                obj.log{end + 1} = {X, F, V};
            end
            obj.nfe = obj.nfe + size(X, 1);
        end

        function sample = scaling_sample(obj, m, c)
            % evaluate random solutions so the scales come from at least SCALING_SAMPLE rows
            k = obj.SCALING_SAMPLE - m;
            if ~isempty(obj.max_nfe)
                k = min(k, obj.max_nfe - obj.nfe - m);
            end
            if k <= 0 || isempty(obj.rng)
                sample = {};
                return
            end
            X = obj.rng.random(k, obj.problem.code_size);
            [f, v] = obj.evaluate_codes(X);
            if size(v, 2) == 0
                v = zeros(k, c);
            elseif size(v, 2) ~= c
                error("ypea:objective", "Every solution must return the same number of constraints, got %d and %d.", ...
                    c, size(v, 2));
            end
            sample = {X, f, v};
        end

        function v = reduce(obj, P)
            % total violation of each row: the raw sum, or the scaled sum of the parts
            if size(P, 2) == 0
                v = zeros(size(P, 1), 1);
            elseif ~obj.parts || isempty(obj.constraint_scale)
                v = sum(P, 2);
            elseif size(P, 2) ~= numel(obj.constraint_scale)
                error("ypea:objective", "constraint_scaling has %d entries, but the objective returned %d constraints.", ...
                    numel(obj.constraint_scale), size(P, 2));
            else
                v = sum(P ./ obj.constraint_scale, 2);
            end
        end

        function [F, P] = evaluate_codes(obj, X)
            % objective values and violation parts of codes X
            p = obj.problem;
            if ~isempty(obj.source)
                [F, P, count] = obj.source.answer(X);
                if count >= 2
                    obj.constrained = true;
                end
                return
            end
            n = size(X, 1);
            sols = p.decode(X);
            if p.vectorized
                [obj.outputs, outs] = p.call_objective(obj.outputs, sols);
            else
                outs = cell(n, 1);
                first = 1;
                if obj.parallel && n > 1
                    if isempty(obj.outputs)  % the number of outputs is found once, by a serial call
                        [obj.outputs, outs{1}] = p.call_objective(obj.outputs, sols(1));
                        first = 2;
                    end
                    count = obj.outputs;
                    rest = sols(first:n);
                    part = cell(numel(rest), 1);
                    parfor i = 1:numel(rest)
                        [~, part{i}] = p.call_objective(count, rest(i));
                    end
                    outs(first:n) = part;
                else
                    for i = 1:n
                        [obj.outputs, outs{i}] = p.call_objective(obj.outputs, sols(i));
                    end
                end
            end
            [F, P] = p.parse_outputs(outs, obj.outputs, n);
            if obj.outputs >= 2
                obj.constrained = true;
            end
        end

        function update_archive(obj, X, F, V)
            % Add a batch to the archive, with the same result and trace as adding its rows
            % one at a time. A row enters when no archive member and no earlier row of the
            % batch dominates it or has the same objective values and violation. It removes
            % the members it dominates. Then, with max_archive, the most crowded member is
            % removed one at a time (the crowding distance is computed again after each
            % removal) until the archive fits. So inside a batch the archive may hold more
            % than max_archive. The archive always follows constrained domination, whatever
            % the run's constraint handling.
            n = size(X, 1);
            A = obj.archive;
            blocks = @(F1, V1, F2, V2) obj.cmp.dominance(F1, V1, F2, V2, "feasibility") | ...
                (ypea.internal.Evaluator.same_rows(F1, F2) & (V1(:) == V2(:)'));  % row i dominates or equals row j
            blocked = any(blocks(F, V, F, V) & triu(true(n), 1), 1)';
            if ~isempty(A) && length(A) > 0
                blocked = blocked | any(blocks(A.F, A.V, F, V), 1)';
            end
            new = find(~blocked);
            if isempty(new)
                return
            end
            first_id = numel(obj.trace_nfe);
            nfe_new = obj.nfe + new;
            obj.trace_nfe = [obj.trace_nfe; nfe_new];
            obj.trace_f = [obj.trace_f; F(new, :)];
            obj.trace_v = [obj.trace_v; V(new)];
            obj.trace_removed = [obj.trace_removed; -ones(numel(new), 1)];
            Fn = F(new, :);
            Vn = V(new);
            % entrants removed by later entrants
            k = numel(new);
            kill = obj.cmp.dominance(Fn, Vn, Fn, Vn, "feasibility") & tril(true(k), -1);
            gone_new = ypea.internal.Evaluator.removed_by(kill, nfe_new);
            keep_new = gone_new == 0;
            lost = find(~keep_new);
            obj.trace_removed(first_id + lost) = gone_new(lost);
            X_new = X(new(keep_new), :);
            F_new = Fn(keep_new, :);
            V_new = Vn(keep_new);
            ids_new = first_id + find(keep_new);
            if ~isempty(A) && length(A) > 0
                gone = ypea.internal.Evaluator.removed_by(obj.cmp.dominance(Fn, Vn, A.F, A.V, "feasibility"), nfe_new);
                hit = find(gone);
                obj.trace_removed(obj.archive_ids(hit)) = gone(hit);
                keep = gone == 0;
                X_new = [A.X(keep, :); X_new];
                F_new = [A.F(keep, :); F_new];
                V_new = [A.V(keep); V_new];
                ids_new = [obj.archive_ids(keep); ids_new];
            end
            if ~isempty(obj.max_archive) && numel(V_new) > obj.max_archive
                keep = true(numel(V_new), 1);
                for t = 1:numel(V_new) - obj.max_archive
                    idx = find(keep);
                    [~, m] = min(obj.cmp.crowding_distance(F_new(idx, :)));
                    j = idx(m);
                    keep(j) = false;
                    obj.trace_removed(ids_new(j)) = obj.nfe + n;
                end
                X_new = X_new(keep, :);
                F_new = F_new(keep, :);
                V_new = V_new(keep);
                ids_new = ids_new(keep);
            end
            obj.archive = ypea.Population(X_new, F_new, V_new);
            obj.archive_ids = ids_new;
        end

        function update_best(obj, X, F, V)
            [p, s] = obj.cmp.keys(F, V);
            if isempty(obj.best)
                cand = 1:numel(p);
                bp = [];
                bs = [];
            else
                bp = obj.best_keys(1);
                bs = obj.best_keys(2);
                cand = find((p < bp) | ((p == bp) & (s < bs)))';
                if isempty(cand)
                    return  % the best did not change, so neither did the target check
                end
            end
            % walk the candidates in order, so each improvement gets its exact NFE
            last = [];
            for i = cand
                if (isempty(last) && isempty(obj.best)) || p(i) < bp || (p(i) == bp && s(i) < bs)
                    bp = p(i);
                    bs = s(i);
                    last = i;
                    obj.trace_nfe(end + 1, 1) = obj.nfe + last;
                    obj.trace_f(end + 1, 1) = F(last);
                    obj.trace_v(end + 1, 1) = V(last);
                end
            end
            obj.best_keys = [bp, bs];
            obj.best = ypea.Population(X(last, :), F(last, :), V(last));
            if ~isempty(obj.target) && obj.stop_reason == "" && obj.cmp.reached(obj.best.F, obj.best.V, obj.target)
                obj.stop_reason = "target";
            end
        end

        function update_feasible(obj, X, F, V)
            % the best feasible solution by objective value alone (the first of equal ones)
            f = obj.cmp.sign * F(:, 1);
            ok = V <= 0;
            if isempty(obj.best_feasible)
                cand = find(ok)';
                bf = [];
            else
                bf = obj.feasible_key;
                cand = find(ok & (f < bf))';
            end
            last = [];
            for i = cand
                if (isempty(last) && isempty(obj.best_feasible)) || f(i) < bf
                    bf = f(i);
                    last = i;
                    obj.feasible_trace_nfe(end + 1, 1) = obj.nfe + last;
                    obj.feasible_trace_f(end + 1, 1) = F(last);
                end
            end
            if ~isempty(last)
                obj.feasible_key = bf;
                obj.best_feasible = ypea.Population(X(last, :), F(last, :), V(last));
            end
        end
    end

    methods (Static, Access = private)
        function tf = same_rows(A, B)
            % tf(i, j): row i of A equals row j of B in every column
            tf = A(:, 1) == B(:, 1)';
            for k = 2:size(A, 2)
                tf = tf & (A(:, k) == B(:, k)');
            end
        end

        function g = removed_by(kill, nfe_new)
            % kill(i, j): entrant i removes member j. The NFE of the first such entrant, or 0
            [hit, first] = max(kill, [], 1);
            g = zeros(size(kill, 2), 1);
            g(hit) = nfe_new(first(hit));
        end

        function s = scales(P)
            % scale of each constraint: its largest finite violation, or 1 if that is below MIN_SCALE
            P(~isfinite(P)) = 0;
            s = max(P, [], 1);
            s(s < ypea.internal.Evaluator.MIN_SCALE) = 1;
        end
    end
end
