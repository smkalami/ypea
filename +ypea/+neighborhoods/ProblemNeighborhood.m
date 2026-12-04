classdef ProblemNeighborhood < handle
    %PROBLEMNEIGHBORHOOD The moves of all variables of a problem, on code vectors.
    %   nb = ypea.neighborhoods.ProblemNeighborhood(problem, moves, real_moves=
    %   "coordinate", step=0.1, inversion_attribute="edges")
    %   moves is empty (every kind, and real_moves for Real variables) or a
    %   struct whose fields are variable names or type names, each with the
    %   move kinds of that variable, for example struct("Permutation",
    %   "inversion") or struct("x", ["swap" "insertion"]). A variable name
    %   comes before a type name. step is the Real step as a fraction of the
    %   range. A random move picks a variable, then a kind, uniformly at
    %   random.
    %
    %   Candidates are returned as a struct: groups (one per variable and
    %   kind: v, kind and the move matrix M), and for each candidate g (its
    %   group) and j (its row in that group's M).

    properties (SetAccess = private)
        problem
        parts      % cell of ypea.neighborhoods.Neighborhood, one per variable
        n_vars
    end

    properties (Dependent)
        step       % the Real step of the Real variables, or [] when there are none
        has_real
        levels     % the largest number of kinds of a variable (VND levels)
    end

    methods
        function obj = ProblemNeighborhood(problem, moves, varargin)
            if nargin < 2
                moves = [];
            end
            o = ypea.internal.parse_args(varargin, string.empty, ...
                struct("real_moves", "coordinate", "step", 0.1, "inversion_attribute", "edges"), ...
                "ypea.neighborhoods.ProblemNeighborhood");
            obj.problem = problem;
            obj.n_vars = numel(problem.vars);
            obj.parts = cell(1, obj.n_vars);
            for v = 1:obj.n_vars
                var = problem.vars{v};
                kinds = [];
                type = extractAfter(string(class(var)), "ypea.");
                if isstruct(moves) && isfield(moves, var.name)
                    kinds = moves.(var.name);
                elseif isstruct(moves) && isfield(moves, type)
                    kinds = moves.(type);
                end
                if isempty(kinds) && isa(var, "ypea.Real")
                    kinds = o.real_moves;
                end
                obj.parts{v} = ypea.neighborhoods.for_variable(var, kinds, step=o.step, ...
                    inversion_attribute=o.inversion_attribute);
            end
        end

        function s = get.step(obj)
            s = [];
            for v = 1:obj.n_vars
                if isa(obj.parts{v}, "ypea.neighborhoods.RealNeighborhood")
                    s = obj.parts{v}.step;
                    return
                end
            end
        end

        function set.step(obj, value)
            for v = 1:obj.n_vars %#ok<MCSUP>
                if isa(obj.parts{v}, "ypea.neighborhoods.RealNeighborhood") %#ok<MCSUP>
                    obj.parts{v}.step = value; %#ok<MCSUP>
                end
            end
        end

        function tf = get.has_real(obj)
            tf = any(cellfun(@(p) isa(p, "ypea.neighborhoods.RealNeighborhood"), obj.parts));
        end

        function n = get.levels(obj)
            n = max(cellfun(@(p) numel(p.kinds), obj.parts));
        end

        function values = values(obj, code)
            %VALUES The row values of each variable, a cell of cells.
            code = reshape(double(code), 1, []);
            values = cell(1, obj.n_vars);
            for v = 1:obj.n_vars
                values{v} = obj.parts{v}.split(code(obj.problem.starts(v):obj.problem.stops(v)));
            end
        end

        function [V, K] = kinds_of(obj, level)
            % (variable, kind) pairs of a level: all kinds (level empty), or the level-th kind of each variable
            V = zeros(0, 1);
            K = strings(0, 1);
            for v = 1:obj.n_vars
                kinds = obj.parts{v}.kinds;
                if isempty(level)
                    V = [V; repmat(v, numel(kinds), 1)]; %#ok<AGROW>
                    K = [K; kinds(:)]; %#ok<AGROW>
                elseif level <= numel(kinds)
                    V(end + 1, 1) = v; %#ok<AGROW>
                    K(end + 1, 1) = kinds(level); %#ok<AGROW>
                end
            end
        end

        function n = count(obj, values, level)
            if nargin < 3
                level = [];
            end
            [V, K] = obj.kinds_of(level);
            n = 0;
            for t = 1:numel(V)
                n = n + obj.parts{V(t)}.count(values{V(t)}, K(t));
            end
        end

        function n = pass_size(obj, values, level)
            %PASS_SIZE The moves of one pass: the count, with unlimited kinds counted by sample_count.
            if nargin < 3
                level = [];
            end
            [V, K] = obj.kinds_of(level);
            n = 0;
            for t = 1:numel(V)
                c = obj.parts{V(t)}.count(values{V(t)}, K(t));
                if ~isfinite(c)
                    c = obj.parts{V(t)}.sample_count(values{V(t)}, K(t));
                end
                n = n + c;
            end
        end

        function [cand, codes] = candidates(obj, code, values, size_, rng, level, shuffle)
            %CANDIDATES Moves of the solution code: all of them when there are at most
            %   size_, otherwise size_ random ones (repeated neighbors dropped).
            if nargin < 6
                level = [];
            end
            if nargin < 7
                shuffle = false;
            end
            code = reshape(double(code), 1, []);
            [V, K] = obj.kinds_of(level);
            counts = zeros(numel(V), 1);
            for t = 1:numel(V)
                counts(t) = obj.parts{V(t)}.count(values{V(t)}, K(t));
            end
            keep = counts > 0;
            V = V(keep);
            K = K(keep);
            counts = counts(keep);
            groups = struct("v", {}, "kind", {}, "M", {});
            if isempty(V)
                cand = struct("groups", groups, "g", zeros(0, 1), "j", zeros(0, 1));
                codes = zeros(0, numel(code));
                return
            end
            total = sum(counts);
            if ~isfinite(total)
                size_ = min(size_, obj.pass_size(values, level));
            end
            if total <= size_
                for t = 1:numel(V)
                    groups(end + 1) = struct("v", V(t), "kind", K(t), ...
                        "M", obj.parts{V(t)}.moves(values{V(t)}, K(t))); %#ok<AGROW>
                end
            else
                vs = unique(V)';
                if numel(vs) > 1
                    pick_v = vs(rng.index(numel(vs), size_, 1));
                else
                    pick_v = repmat(vs, size_, 1);
                end
                for v = vs
                    ks = K(V == v);
                    n = sum(pick_v == v);
                    if numel(ks) > 1
                        pick_k = rng.index(numel(ks), n, 1);
                    else
                        pick_k = ones(n, 1);
                    end
                    for i = 1:numel(ks)
                        m = sum(pick_k == i);
                        if m > 0
                            groups(end + 1) = struct("v", v, "kind", ks(i), ...
                                "M", obj.parts{v}.sample(values{v}, ks(i), m, rng)); %#ok<AGROW>
                        end
                    end
                end
            end
            sizes = arrayfun(@(s) size(s.M, 1), groups);
            g = reshape(repelem((1:numel(groups))', sizes(:)), [], 1);
            j = zeros(numel(g), 1);
            starts = [0, cumsum(sizes)];
            for i = 1:numel(groups)
                j(starts(i) + 1:starts(i + 1)) = 1:sizes(i);
            end
            codes = obj.neighbors(code, values, groups);
            if total > size_  % drop repeated neighbors, keeping the first
                [~, first] = unique(codes, "rows", "stable");
                g = g(first);
                j = j(first);
                codes = codes(first, :);
            end
            if shuffle && numel(g) > 1
                order = rng.permutation(numel(g));
                g = g(order);
                j = j(order);
                codes = codes(order, :);
            end
            cand = struct("groups", groups, "g", g, "j", j);
        end

        function codes = neighbors(obj, code, values, groups)
            %NEIGHBORS Codes of the neighbors for groups of (variable, kind, moves).
            parts_ = cell(numel(groups), 1);
            for i = 1:numel(groups)
                v = groups(i).v;
                a = obj.problem.starts(v);
                b = obj.problem.stops(v);
                C = repmat(code, size(groups(i).M, 1), 1);
                C(:, a:b) = obj.parts{v}.codes(code(a:b), values{v}, groups(i).kind, groups(i).M);
                parts_{i} = C;
            end
            codes = vertcat(parts_{:});
            if isempty(codes)
                codes = zeros(0, numel(code));
            end
        end

        function [made, checked] = attributes(obj, values, cand)
            %ATTRIBUTES (made, checked) attribute keys of each candidate (n x 2, -1 for none).
            n = numel(cand.g);
            made = -ones(n, 2);
            checked = -ones(n, 2);
            for i = 1:numel(cand.groups)
                idx = find(cand.g == i);
                if isempty(idx)
                    continue
                end
                gr = cand.groups(i);
                [a, c] = obj.parts{gr.v}.attributes(values{gr.v}, gr.kind, gr.M(cand.j(idx), :));
                a(a >= 0) = a(a >= 0) * obj.n_vars + gr.v - 1;
                c(c >= 0) = c(c >= 0) * obj.n_vars + gr.v - 1;
                made(idx, :) = a;
                checked(idx, :) = c;
            end
        end

        function code = random_moves(obj, code, k, rng, distinct, level)
            %RANDOM_MOVES Apply k random moves one after another (VNS shaking) and return
            %   the new code. With distinct, each move changes elements that earlier moves
            %   left alone, when one of 10 random moves does.
            if nargin < 5
                distinct = true;
            end
            if nargin < 6
                level = [];
            end
            code = reshape(double(code), 1, []);
            used = zeros(0, 1);
            if distinct
                tries = 10;
            else
                tries = 1;
            end
            for step_ = 1:k
                values = obj.values(code);
                [cand, codes] = obj.candidates(code, values, tries, rng, level, true);
                if isempty(cand.g)
                    return
                end
                pick = 1;
                keys = obj.touched_keys(values, cand, 1);
                if distinct
                    for i = 1:numel(cand.g)  % the first move that leaves earlier changes alone
                        ki = obj.touched_keys(values, cand, i);
                        if ~any(ismember(ki, used))
                            pick = i;
                            keys = ki;
                            break
                        end
                    end
                end
                used = union(used, keys);
                code = codes(pick, :);
            end
        end
    end

    methods (Access = private)
        function keys = touched_keys(obj, values, cand, i)
            % the elements a candidate changes, one number per (variable, element)
            gr = cand.groups(cand.g(i));
            t = obj.parts{gr.v}.touched(values{gr.v}, gr.kind, gr.M(cand.j(i), :));
            if isempty(t)
                keys = zeros(0, 1);
            else
                e = t(t >= 0);
                keys = e(:) * obj.n_vars + gr.v - 1;
            end
        end
    end
end
