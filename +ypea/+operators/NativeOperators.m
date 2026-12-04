classdef NativeOperators < handle
    %NATIVEOPERATORS The native operators of one run.
    %   For each variable: the user's operators where given (the operators
    %   struct, then the native crossover and mutation operators for the
    %   variable classes they list), otherwise the defaults, otherwise the
    %   algorithm's code operators on that variable's slice of the codes.
    %
    %   ops = ypea.operators.NativeOperators(problem, operators, crossover=[],
    %       mutation=[], code_types=[], alpha=, rate=, sigma=)
    %
    %   operators is a struct with one field per variable name. Each field
    %   holds an object with crossover and mutate methods (for example
    %   ypea.operators.PermutationOperators), a struct with fields crossover
    %   and mutate (function handles), or a cell {crossover, mutate}. A
    %   missing or empty entry keeps the default.

    properties (SetAccess = private)
        vars
        starts
        stops
        defaults   % cell: default operators of each variable, or []
        user       % cell: struct with fields crossover and mutate (handles or [])
        native     % struct with fields crossover and mutate (operators or [])
    end

    methods
        function obj = NativeOperators(problem, operators, varargin)
            [rest, o] = ypea.operators.PermutationOperators.take(varargin, ["crossover", "mutation", "code_types"]);
            if nargin < 2 || isempty(operators)
                operators = struct();
            end
            names = string(cellfun(@(v) char(v.name), problem.vars, "UniformOutput", false));
            unknown = setdiff(string(fieldnames(operators)), names);
            if ~isempty(unknown)
                error("ypea:settings", "operators given for unknown variables: %s", strjoin(unknown, ", "));
            end
            code_types = strings(1, 0);
            if isfield(o, "code_types")
                code_types = type_names(o.code_types);
            end
            obj.vars = problem.vars;
            obj.starts = problem.starts;
            obj.stops = problem.stops;
            k = numel(obj.vars);
            obj.defaults = cell(1, k);
            obj.user = cell(1, k);
            for j = 1:k
                v = obj.vars{j};
                if ~any(class(v) == code_types)
                    obj.defaults{j} = ypea.operators.default_operators(v, rest{:});
                end
                entry = [];
                if isfield(operators, v.name)
                    entry = operators.(v.name);
                end
                obj.user{j} = user_entry(entry);
            end
            obj.native = struct("crossover", [], "mutate", []);
            if isfield(o, "crossover")
                obj.native.crossover = o.crossover;
            end
            if isfield(o, "mutation")
                obj.native.mutate = o.mutation;
            end
        end

        function set_sigma(obj, sigma)
            for j = 1:numel(obj.defaults)
                if ~isempty(obj.defaults{j})
                    obj.defaults{j}.sigma = sigma;
                end
            end
        end

        function out = apply(obj, method, parents, rng, fallback)
            %APPLY Apply method ("crossover" or "mutate") to the code batches in the cell parents.
            %   fallback(code slices...) returns a cell of code slices.
            out = parents;
            k = numel(obj.vars);
            n = size(parents{1}, 1);
            picked = [];
            if method == "mutate" && k > 1
                % each variable mutates with probability 1/k, and at least one per row, so a good
                % move in one variable is not always paired with forced changes in all the others
                picked = rng.random(n, k) < 1 / k;
                none = find(~any(picked, 2));
                if ~isempty(none)
                    picked(sub2ind([n, k], none, rng.index(k, numel(none), 1))) = true;
                end
            end
            for j = 1:k
                v = obj.vars{j};
                if isempty(picked)
                    rows = (1:n)';
                else
                    rows = find(picked(:, j));
                    if isempty(rows)
                        continue
                    end
                end
                cols = obj.starts(j):obj.stops(j);
                parts = cell(1, numel(parents));
                for p = 1:numel(parents)
                    parts{p} = parents{p}(rows, cols);
                end
                fn = obj.user{j}.(method);
                op = obj.native.(method);
                if isempty(fn) && ~isempty(op) && any(class(v) == op.types)
                    fn = @(varargin) op.apply(varargin{:});
                end
                if isempty(fn) && ~isempty(obj.defaults{j})
                    d = obj.defaults{j};
                    if method == "crossover"
                        fn = @(a, b, r) d.crossover(a, b, r);
                    else
                        fn = @(a, r) d.mutate(a, r);
                    end
                end
                if isempty(fn)
                    ys = fallback(parts{:});
                else
                    decoded = cell(1, numel(parts));
                    for p = 1:numel(parts)
                        decoded{p} = v.decode(parts{p});
                    end
                    if method == "crossover"
                        [y1, y2] = fn(decoded{1}, decoded{2}, rng);
                        ys = {encode_batch(v, y1), encode_batch(v, y2)};
                    else
                        ys = {encode_batch(v, fn(decoded{1}, rng))};
                    end
                end
                for p = 1:numel(out)
                    out{p}(rows, cols) = ys{p};
                end
            end
        end
    end
end

function u = user_entry(entry)
% a struct with fields crossover and mutate, each a function handle or []
u = struct("crossover", [], "mutate", []);
if isempty(entry)
    return
end
if iscell(entry)
    u.crossover = entry{1};
    if numel(entry) > 1
        u.mutate = entry{2};
    end
elseif isstruct(entry)
    if isfield(entry, "crossover")
        u.crossover = entry.crossover;
    end
    if isfield(entry, "mutate")
        u.mutate = entry.mutate;
    end
elseif isobject(entry)
    if ismethod(entry, "crossover")
        u.crossover = @(a, b, r) entry.crossover(a, b, r);
    end
    if ismethod(entry, "mutate")
        u.mutate = @(a, r) entry.mutate(a, r);
    end
else
    error("ypea:settings", "An operators entry must be an object, a struct or a cell {crossover, mutate}.");
end
end

function codes = encode_batch(v, batch)
n = size(batch, 1);
codes = zeros(n, v.code_size);
for i = 1:n
    codes(i, :) = v.encode(v.value_at(batch, i));
end
end
