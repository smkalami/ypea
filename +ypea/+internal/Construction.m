classdef Construction < handle
    %CONSTRUCTION Step by step construction of solutions from choice weights, for the
    %   ant colony algorithms and GRASP.
    %
    %   Each supported variable (one row at a time for variables with count)
    %   is a part with its own weight table, one entry per choice an ant can
    %   make:
    %   Permutation and Selection  item j right after item i, (n + 1) x n with
    %                   a start row n + 1 ("successor"), n x n for a closed tour,
    %                   or item at position, k x n ("position"). Each step adds
    %                   an unused item.
    %   Integer and Binary  components x values. One step picks a value for
    %                   every component.
    %   BinarySelection  1 x n. Each step adds an unused item, k times.
    %   Partition and BinaryPartition  n x k. One step picks a group for every item.
    %
    %   Real and FixedSum variables have no discrete choices. Every choice an
    %   ant made is a linear index into its part's table (used), so deposits
    %   and updates are the same for every type.

    properties (Constant)
        max_table = 1e7  % entries in one Integer weight table
    end

    properties (SetAccess = private)
        problem
        parts = {}     % one struct per part
        names = strings(1, 0)  % the variable name of each part
        steps = 0      % choices one ant makes
        choices = 0    % mean number of options per choice
    end

    properties
        W = {}  % the weights of the current build: on_step may change them (ACS)
    end

    methods
        function obj = Construction(problem, pheromone, tour, order, algorithm)
            if nargin < 5 || isempty(algorithm)
                algorithm = "The ant colony algorithms and GRASP";  % named in the error messages
            end
            if nargin < 2
                pheromone = "successor";
            end
            if nargin < 3
                tour = false;
            end
            if nargin < 4
                order = "random";
            end
            obj.problem = problem;
            for v = 1:numel(problem.vars)
                var = problem.vars{v};
                a = problem.starts(v);
                if isa(var, "ypea.Real") || isa(var, "ypea.FixedSum")
                    error("ypea:settings", "%s builds discrete solutions and does not accept the %s " + ...
                        "variable ""%s"". For real or fixed-sum variables use ACOR, L-SHADE, DE or GA, " + ...
                        "or a local search method.", algorithm, extractAfter(string(class(var)), "ypea."), var.name);
                end
                if isa(var, "ypea.Integer")
                    obj.add(values_part(var, a, algorithm), var.name);
                    continue
                end
                for r = 1:var.rows
                    lo = a + (r - 1) * var.row_code_size;
                    if isa(var, "ypea.Permutation") || isa(var, "ypea.Selection")
                        part = sequence_part(var, lo, string(pheromone), tour, string(order));
                    elseif isa(var, "ypea.BinarySelection")
                        part = subset_part(var, lo);
                    elseif isa(var, "ypea.Partition")
                        part = groups_part(var, lo);
                    else
                        error("ypea:settings", "%s: unsupported variable type %s.", var.name, class(var));
                    end
                    part.row = r;
                    obj.add(part, var.name);
                end
            end
            s = cellfun(@(p) p.steps, obj.parts);
            c = cellfun(@(p) p.choices, obj.parts);
            obj.steps = sum(s);
            obj.choices = sum(s .* c) / obj.steps;
        end

        function out = heuristic(obj, h)
            %HEURISTIC One table per part from h: empty, or a struct whose fields are
            %   variable names, each an array of the variable's table size (a cell
            %   with one array per row for a variable with count).
            if isempty(h)
                h = struct();
            end
            unknown = setdiff(string(fieldnames(h))', obj.names);
            ypea.internal.check(isempty(unknown), "heuristic names unknown variables: " + strjoin(unknown, ", ") + ".");
            out = cell(1, numel(obj.parts));
            for i = 1:numel(obj.parts)
                part = obj.parts{i};
                name = obj.names(i);
                if ~isfield(h, name)
                    out{i} = ones(part.shape);
                    continue
                end
                hi = h.(name);
                if iscell(hi)
                    ypea.internal.check(numel(hi) == part.var.rows, sprintf( ...
                        "heuristic.%s must be one array, or a cell with one array per row (%d).", name, part.var.rows));
                    hi = hi{part.row};
                end
                ypea.internal.check(isnumeric(hi) || islogical(hi), sprintf("heuristic.%s must be numeric.", name));
                t = part_heuristic(part, double(hi));
                ypea.internal.check(~isempty(t), sprintf("heuristic.%s must have size %s, got %s.", ...
                    name, mat2str(part.user_shape), mat2str(size(hi))));
                ypea.internal.check(~any(isnan(t(:)) | t(:) < 0), sprintf("heuristic.%s must be nonnegative.", name));
                out{i} = t;
            end
        end

        function X = build(obj, weights, m, rng, q0, on_step, rcl)
            %BUILD Codes of m new solutions. on_step(i, idx) sees the table indices
            %   (m x 1, or m x 2 for both directions of a tour) chosen in part i at each
            %   step, and may change obj.W{i}. rcl is GRASP's alpha (see ypea.internal.pick).
            if nargin < 5
                q0 = 0;
            end
            if nargin < 6
                on_step = [];
            end
            if nargin < 7
                rcl = [];
            end
            obj.W = weights;
            X = zeros(m, obj.problem.code_size);
            for i = 1:numel(obj.parts)
                part = obj.parts{i};
                if isempty(on_step)
                    hook = @(idx) [];
                else
                    hook = @(idx) on_step(i, mirrored(part, idx));
                end
                X(:, part.a:part.b) = obj.build_part(i, m, rng, q0, hook, rcl);
            end
        end

        function U = used(obj, X)
            %USED Table indices (rows of X x choices) of the choices that build each row
            %   of X, one matrix per part (both directions for tours).
            U = cell(1, numel(obj.parts));
            for i = 1:numel(obj.parts)
                part = obj.parts{i};
                U{i} = mirrored(part, used_part(part, X(:, part.a:part.b)));
            end
        end
    end

    methods (Access = private)
        function add(obj, part, name)
            obj.parts{end + 1} = part;
            obj.names(end + 1) = string(name);
        end

        function codes = build_part(obj, i, m, rng, q0, hook, rcl)
            part = obj.parts{i};
            rows = (1:m)';
            switch part.type
                case "sequence"
                    n = part.n;
                    free = true(m, n);
                    seq = zeros(m, part.k);
                    if part.model == "position"
                        if part.order == "random"
                            [~, pos] = sort(rng.random(m, part.k), 2);
                        else
                            pos = repmat(1:part.k, m, 1);
                        end
                        for s = 1:part.k
                            p = pos(:, s);
                            w = obj.W{i};
                            c = ypea.internal.pick(w(p, :), free, rng.random(m, 1), greedy_mask(rng, m, q0), rcl);
                            seq(sub2ind([m, part.k], rows, p)) = c;
                            free(sub2ind([m, n], rows, c)) = false;
                            hook(sub2ind(part.shape, p, c));
                        end
                    else
                        start = 1;
                        cur = repmat(n + 1, m, 1);  % the start row
                        if part.tour
                            cur = rng.index(n, m, 1);
                            seq(:, 1) = cur;
                            free(sub2ind([m, n], rows, cur)) = false;
                            start = 2;
                        end
                        for s = start:part.k
                            w = obj.W{i};
                            c = ypea.internal.pick(w(cur, :), free, rng.random(m, 1), greedy_mask(rng, m, q0), rcl);
                            hook(sub2ind(part.shape, cur, c));
                            seq(:, s) = c;
                            free(sub2ind([m, n], rows, c)) = false;
                            cur = c;
                        end
                        if part.closed
                            hook(sub2ind(part.shape, cur, seq(:, 1)));
                        end
                    end
                    codes = ypea.RowVariable.ranks_to_codes(seq, n);
                case "values"
                    d = part.shape(1);
                    w = obj.W{i};
                    c = ypea.internal.pick(repmat(w, m, 1), repmat(part.allowed, m, 1), rng.random(m * d, 1), ...
                        greedy_mask(rng, m * d, q0), rcl);
                    c = reshape(c, d, m)';  % one row per ant
                    hook(sub2ind(part.shape, repmat(1:d, m, 1), c));
                    codes = (c - 0.5) ./ part.width;
                case "subset"
                    free = true(m, part.n);
                    items = zeros(m, part.k);
                    for s = 1:part.k
                        w = obj.W{i};
                        c = ypea.internal.pick(repmat(w, m, 1), free, rng.random(m, 1), greedy_mask(rng, m, q0), rcl);
                        items(:, s) = c;
                        free(sub2ind([m, part.n], rows, c)) = false;
                        hook(c);
                    end
                    codes = ypea.RowVariable.ranks_to_codes(items, part.n);
                case "groups"
                    n = part.n;
                    k = part.k;
                    w = obj.W{i};
                    g = ypea.internal.pick(repmat(w, m, 1), true(m * n, k), rng.random(m * n, 1), ...
                        greedy_mask(rng, m * n, q0), rcl);
                    g = reshape(g, n, m)';
                    hook(sub2ind(part.shape, repmat(1:n, m, 1), g));
                    % items of group j sort between separators j - 1 and j (keys j / k), in index order
                    codes = [(g - 0.5) / k, repmat((1:k - 1) / k, m, 1)];
            end
        end
    end
end

function part = base_part(type, var, a, b)
part = struct("type", type, "var", var, "a", a, "b", b, "row", 1, "shape", [], "user_shape", [], ...
    "steps", 0, "choices", 0, "mirror", false, "n", 0, "k", 0, "model", "", "order", "", ...
    "tour", false, "closed", false, "width", [], "allowed", []);
end

function part = sequence_part(var, a, model, tour, order)
part = base_part("sequence", var, a, a + var.row_code_size - 1);
part.n = var.n;
if isa(var, "ypea.Permutation")
    part.k = var.n;
else
    part.k = var.k;
end
part.model = model;
part.order = order;
part.tour = tour && model == "successor";
part.closed = part.tour && part.k == part.n;
part.mirror = part.tour;
if model == "position"
    part.shape = [part.k, part.n];
    part.user_shape = part.shape;
else
    part.user_shape = [part.n, part.n];
    if part.tour
        part.shape = [part.n, part.n];
    else
        part.shape = [part.n + 1, part.n];
    end
end
part.steps = part.k;
part.choices = part.n - (part.k - 1) / 2;
end

function part = values_part(var, a, algorithm)
part = base_part("values", var, a, a + var.code_size - 1);
part.width = var.ub - var.lb + 1;  % a row, in code order
d = numel(part.width);
top = max(part.width);
ypea.internal.check(d * top <= ypea.internal.Construction.max_table, sprintf( ...
    "%s: the integer variable ""%s"" has too many values for a construction table (%d components x %d " + ...
    "values). Use a smaller range, or an algorithm that searches the codes, such as GA or DE.", algorithm, var.name, d, top));
part.shape = [d, top];
part.user_shape = [d, top];
part.allowed = (1:top) <= part.width';
part.steps = d;
part.choices = mean(part.width);
end

function part = subset_part(var, a)
part = base_part("subset", var, a, a + var.row_code_size - 1);
part.n = var.n;
part.k = var.k;
part.shape = [1, var.n];
part.user_shape = part.shape;
part.steps = var.k;
part.choices = var.n - (var.k - 1) / 2;
end

function part = groups_part(var, a)
part = base_part("groups", var, a, a + var.row_code_size - 1);
part.n = var.n;
part.k = var.k;
part.shape = [var.n, var.k];
part.user_shape = part.shape;
part.steps = var.n;
part.choices = var.k;
end

function t = part_heuristic(part, h)
% the user's array as a full table, or [] when its size does not fit
us = part.user_shape;
if isequal(size(h), us)
    t = h;
elseif numel(h) == prod(us) && (part.type == "values" || part.type == "subset")
    t = reshape(h, us);  % Integer: the variable's shape x values, in code order. BinarySelection: n values
elseif ismatrix(h) && all(size(h) == us | size(h) == 1)
    t = h + zeros(us);
else
    t = [];
    return
end
if part.type == "sequence" && ~isequal(part.shape, us)
    t = [t; ones(1, part.n)];  % the start row
end
end

function idx = mirrored(part, idx)
% for tours, every pair counts in both directions
if ~part.mirror
    return
end
[i, j] = ind2sub(part.shape, idx);
idx = [idx, sub2ind(part.shape, j, i)];
end

function idx = used_part(part, code)
m = size(code, 1);
switch part.type
    case "sequence"
        [~, order] = sort(code, 2);
        seq = order(:, 1:part.k);
        if part.model == "position"
            idx = sub2ind(part.shape, repmat(1:part.k, m, 1), seq);
        elseif part.closed
            idx = sub2ind(part.shape, seq, circshift(seq, -1, 2));
        elseif part.tour
            idx = sub2ind(part.shape, seq(:, 1:end - 1), seq(:, 2:end));
        else
            prev = [repmat(part.n + 1, m, 1), seq(:, 1:end - 1)];
            idx = sub2ind(part.shape, prev, seq);
        end
    case "values"
        c = min(floor(code .* part.width), part.width - 1) + 1;
        idx = sub2ind(part.shape, repmat(1:numel(part.width), m, 1), c);
    case "subset"
        [~, order] = sort(code, 2);
        idx = order(:, 1:part.k);
    case "groups"
        [~, order] = sort(code, 2);
        group = zeros(size(code));
        rows = repmat((1:m)', 1, size(code, 2));
        group(sub2ind(size(code), rows, order)) = cumsum(order > part.n, 2);
        idx = sub2ind(part.shape, repmat(1:part.n, m, 1), group(:, 1:part.n) + 1);
end
end

function g = greedy_mask(rng, m, q0)
if q0 >= 1
    g = true(m, 1);
elseif q0 > 0
    g = rng.random(m, 1) < q0;
else
    g = [];
end
end
