classdef Problem
    %PROBLEM An optimization problem: decision variables, objective, and how solutions are compared.
    %   problem = ypea.Problem(vars=..., objective=..., sense="min", ...)
    %
    %   vars       One variable, or several in braces: {ypea.Real(...), ypea.Permutation(...)}.
    %              Square brackets also work. Names must be unique.
    %   objective  Called with a decoded solution (a struct with one field per
    %              variable). Returns the objective value f, or [f, g] where g
    %              holds inequality constraints (each satisfied when g <= 0), or
    %              [f, g, h] where h holds equality constraints (each satisfied
    %              when h is close to 0, see equality_atol). g may be [] when
    %              there are only equalities. Pass [] to evaluate the solutions
    %              yourself (ask and tell).
    %   outputs    Number of outputs of the objective: 1, 2 or 3. Needed only
    %              for a one-line function @(sol) ... that returns constraints,
    %              because MATLAB cannot tell how many values it returns. A
    %              named function needs nothing.
    %   sense      "min" or "max", or one per objective.
    %   n_obj      Number of objectives (default 1, or the number of senses).
    %   vectorized If true, the objective is called once per batch with a
    %              solution whose fields have one row per solution, and returns
    %              f as an n x 1 column (n x n_obj with several objectives) and g
    %              and h with one row per solution.
    %   constraints  "feasibility" (default, Deb's rules) or "penalty".
    %   penalty    Penalty coefficient for constraints="penalty" (default 1e6).
    %   equality_atol, equality_rtol, equality_scale
    %              An equality h = 0 counts as satisfied when
    %              |h| <= atol + rtol * scale. Otherwise its violation
    %              |h| - (atol + rtol * scale) adds to the total. Defaults 1e-4
    %              (the CEC rule), 1e-6 and 1 (one value, or one per equality).
    %   constraint_scaling  true (default): each constraint is divided by its
    %              largest violation among the first solutions of a run (at least
    %              20), so constraints of different sizes count alike. false adds
    %              the raw violations. A list gives fixed scales, one per
    %              constraint (the inequalities, then the equalities).
    %   name       Name for results and reports.
    %   optimum    Known optimal objective value. Results then report the error.
    %   info       A struct of free metadata.

    properties (SetAccess = private)
        vars                % cell array of variables
        objective           % function handle, or []
        outputs             % 1, 2 or 3, or [] to find out at the first evaluation
        sense               % "min" or "max", or a string array with one per objective
        n_obj               % number of objectives
        vectorized          % true when the objective takes a batch
        constraints         % "feasibility" or "penalty"
        penalty             % penalty coefficient
        comparator          % ypea.Comparator
        equality_atol  % absolute tolerance of the equality constraints
        equality_rtol  % relative tolerance of the equality constraints
        equality_scale  % scale of the relative tolerance, one value or one per equality
        constraint_scaling  % true, false, or a row of fixed scales
        name                % problem name
        optimum             % known optimal value, or []
        code_size           % total number of codes
    end

    properties
        info  % struct of free metadata
    end

    properties (SetAccess = private, Hidden)
        starts  % first code index of each variable
        stops   % last code index of each variable
    end

    methods
        function obj = Problem(varargin)
            defaults = struct("vars", [], "objective", [], "sense", "min", "n_obj", [], ...
                "vectorized", false, "constraints", "feasibility", "penalty", 1e6, ...
                "equality_atol", 1e-4, "equality_rtol", 1e-6, "equality_scale", 1, ...
                "constraint_scaling", true, "name", "", "optimum", [], "info", struct(), "outputs", []);
            o = ypea.internal.parse_args(varargin, string.empty, defaults, "ypea.Problem");

            obj.vars = ypea.Problem.var_list(o.vars);
            names = strings(1, numel(obj.vars));
            for k = 1:numel(obj.vars)
                names(k) = obj.vars{k}.name;
            end
            if numel(unique(names)) ~= numel(names)
                error("ypea:problem", "Variable names must be unique, got %s.", strjoin(names, ", "));
            end
            if ~isempty(o.objective) && ~isa(o.objective, "function_handle")
                error("ypea:problem", "objective must be a function handle or [].");
            end
            obj.objective = o.objective;
            if ~isempty(o.outputs) && ~(isscalar(o.outputs) && any(o.outputs == [1 2 3]))
                error("ypea:problem", "outputs must be 1, 2 or 3.");
            end
            obj.outputs = o.outputs;
            obj.vectorized = logical(o.vectorized);
            if obj.vectorized
                for k = 1:numel(obj.vars)
                    if ~obj.vars{k}.array_valued
                        error("ypea:problem", "Partition variables decode to cell arrays, so the problem cannot be vectorized.");
                    end
                end
            end

            senses = ypea.Comparator.parse_sense(o.sense);
            n_obj = o.n_obj;
            if isempty(n_obj)
                n_obj = numel(senses);
            end
            if ~(isnumeric(n_obj) && isscalar(n_obj) && n_obj >= 1 && n_obj == round(n_obj))
                error("ypea:problem", "n_obj must be a positive integer.");
            end
            if isscalar(senses)
                senses = repmat(senses, 1, n_obj);
            end
            if numel(senses) ~= n_obj
                error("ypea:problem", "sense has %d entries, but the problem has %d objectives.", numel(senses), n_obj);
            end
            obj.n_obj = double(n_obj);
            if obj.n_obj == 1
                obj.sense = senses(1);
            else
                obj.sense = senses;
            end
            obj.constraints = string(o.constraints);
            obj.penalty = o.penalty;
            obj.comparator = ypea.Comparator(obj.sense, obj.constraints, obj.penalty);

            scale = double(o.equality_scale);
            if ~(isscalar(o.equality_atol) && isfinite(o.equality_atol) && o.equality_atol >= 0 ...
                    && isscalar(o.equality_rtol) && isfinite(o.equality_rtol) && o.equality_rtol >= 0 ...
                    && isvector(scale) && all(isfinite(scale)) && all(scale > 0))
                error("ypea:problem", "equality_atol and equality_rtol must be nonnegative, " + ...
                    "and equality_scale a positive number or a list of them.");
            end
            obj.equality_atol = double(o.equality_atol);
            obj.equality_rtol = double(o.equality_rtol);
            obj.equality_scale = scale(:)';

            cs = o.constraint_scaling;
            if ~(islogical(cs) && isscalar(cs))  % a number, even 1, is a fixed scale
                cs = double(cs);
                if ~(isvector(cs) && ~isempty(cs) && all(isfinite(cs)) && all(cs > 0))
                    error("ypea:problem", "constraint_scaling must be true, false or a list of positive numbers, " + ...
                        "one per constraint (the inequalities, then the equalities).");
                end
                cs = cs(:)';
            end
            obj.constraint_scaling = cs;

            obj.name = string(o.name);
            if obj.name == "" && ~isempty(obj.objective)
                obj.name = string(func2str(obj.objective));
                if startsWith(obj.name, "@")
                    obj.name = "problem";
                end
            elseif obj.name == ""
                obj.name = "problem";
            end
            obj.optimum = o.optimum;
            obj.info = o.info;
            sizes = zeros(1, numel(obj.vars));
            for k = 1:numel(obj.vars)
                sizes(k) = obj.vars{k}.code_size;
            end
            obj.stops = cumsum(sizes);
            obj.starts = obj.stops - sizes + 1;
            obj.code_size = obj.stops(end);
        end

        function sols = decode(obj, X)
            %DECODE Decode codes (n x code_size).
            %   Returns an n x 1 struct array of solutions, or one struct
            %   with batch fields when the problem is vectorized.
            if size(X, 2) ~= obj.code_size
                error("ypea:problem", "Expected codes of length %d, got %d.", obj.code_size, size(X, 2));
            end
            n = size(X, 1);
            parts = cell(1, numel(obj.vars));
            for k = 1:numel(obj.vars)
                parts{k} = obj.vars{k}.decode(X(:, obj.starts(k):obj.stops(k)));
            end
            if obj.vectorized
                sols = struct();
                for k = 1:numel(obj.vars)
                    sols.(obj.vars{k}.name) = parts{k};
                end
                return
            end
            args = cell(1, 2 * numel(obj.vars));
            for k = 1:numel(obj.vars)
                values = cell(n, 1);
                for i = 1:n
                    values{i} = obj.vars{k}.value_at(parts{k}, i);
                end
                args{2 * k - 1} = char(obj.vars{k}.name);
                args{2 * k} = values;
            end
            sols = struct(args{:});
            if n == 0
                sols = sols([]);
            end
        end

        function sol = decode_one(obj, x)
            %DECODE_ONE Decode one code vector into a solution struct.
            x = reshape(double(x), 1, []);
            sol = struct();
            for k = 1:numel(obj.vars)
                v = obj.vars{k};
                sol.(v.name) = v.value_at(v.decode(x(obj.starts(k):obj.stops(k))), 1);
            end
        end

        function x = encode(obj, solution)
            %ENCODE Code vector of a solution given as a struct of variable values.
            x = zeros(1, obj.code_size);
            for k = 1:numel(obj.vars)
                v = obj.vars{k};
                x(obj.starts(k):obj.stops(k)) = v.encode(solution.(v.name));
            end
        end

        function X = random_codes(obj, n, rng)
            %RANDOM_CODES n random code vectors in [0, 1], drawn with the ypea.Rng rng.
            X = rng.random(n, obj.code_size);
        end

        function [f, violation] = evaluate(obj, solution)
            %EVALUATE Objective value and total (unscaled) violation of one decoded solution.
            if isempty(obj.objective)
                error("ypea:problem", "This problem has no objective.");
            end
            [count, outs] = obj.call_objective([], solution);
            [f, parts] = obj.parse_one(outs, count);
            violation = sum(parts);
        end
    end

    methods (Hidden)
        function [count, outs] = call_objective(obj, count, arg)
            %CALL_OBJECTIVE Call the objective with the right number of outputs.
            %   count is the known number of outputs, or [] to find it (see the
            %   outputs setting). Returns the count and the outputs as a cell.
            if isempty(count)
                count = obj.outputs;
            end
            if isempty(count)
                k = nargout(obj.objective);
                if k >= 1
                    count = min(k, 3);
                else
                    % a one-line or varargout function: ask for a second output once
                    try
                        [a, b] = obj.objective(arg); %#ok<ASGLU>
                    catch e
                        refused = ["MATLAB:maxlhs", "MATLAB:TooManyOutputs", "MATLAB:unassignedOutputs", ...
                            "MATLAB:deal:narginNargoutMismatch", ...
                            "MATLAB:needMoreRhsOutputs"];  % an indexing expression such as @(s) s.x(1)
                        if ~any(e.identifier == refused)
                            rethrow(e);
                        end
                        count = 1;
                    end
                    if isempty(count)
                        error("ypea:outputs", "The objective is a one-line function that can return more " + ...
                            "than one value, so its constraints are unclear. Set outputs=1 (objective only), " + ...
                            "outputs=2 ([f, g]) or outputs=3 ([f, g, h]) in ypea.Problem.");
                    end
                end
            end
            outs = cell(1, count);
            [outs{:}] = obj.objective(arg);
        end

        function [f, parts] = parse_one(obj, outs, count)
            %PARSE_ONE Objective value(s) and the violation of each constraint of one solution.
            f = double(outs{1});
            if obj.n_obj == 1
                if numel(f) ~= 1
                    error("ypea:objective", "The objective must return one number, got size %s.", mat2str(size(f)));
                end
            else
                if numel(f) ~= obj.n_obj
                    error("ypea:objective", "The objective must return %d values, got %d.", obj.n_obj, numel(f));
                end
                f = f(:)';
            end
            parts = zeros(1, 0);
            if count >= 2 && ~isempty(outs{2})
                g = double(outs{2}(:)');
                g(isnan(g)) = Inf;  % a NaN constraint is infinitely violated
                parts = max(g, 0);
            end
            if count >= 3 && ~isempty(outs{3})
                parts = [parts, obj.equality_parts(double(outs{3}(:)'))];
            end
        end

        function [F, P] = parse_outputs(obj, outs, count, n)
            %PARSE_OUTPUTS Values F (n x n_obj) and violation parts P of a batch of n solutions.
            %   outs holds the outputs of one vectorized call, or one cell of outputs per
            %   solution. Without constraint scaling, P is the raw sum of each solution
            %   (n x 1), and the number of constraints may differ between solutions.
            if obj.vectorized
                [F, P] = obj.parse_batch(outs, count, n);
                return
            end
            F = zeros(n, obj.n_obj);
            rows_ = cell(n, 1);
            for i = 1:n
                [F(i, :), rows_{i}] = obj.parse_one(outs{i}, count);
            end
            counts = cellfun(@numel, rows_);
            if islogical(obj.constraint_scaling) && ~obj.constraint_scaling
                P = cellfun(@sum, rows_);
            elseif numel(unique(counts)) > 1
                error("ypea:objective", "Every solution must return the same number of constraints, got %s.", ...
                    mat2str(unique(counts)'));
            elseif counts(1) == 0
                P = zeros(n, 0);
            else
                P = vertcat(rows_{:});
            end
        end

        function [F, P] = parse_batch(obj, outs, count, n)
            %PARSE_BATCH Values of a vectorized call: F (n x n_obj) and P (n x c) violation parts.
            F = double(outs{1});
            if obj.n_obj == 1
                if numel(F) ~= n
                    error("ypea:objective", "A vectorized objective must return %d values, got size %s.", ...
                        n, mat2str(size(F)));
                end
                F = F(:);
            elseif ~isequal(size(F), [n, obj.n_obj])
                error("ypea:objective", "Vectorized objective values must have size [%d %d], got %s.", ...
                    n, obj.n_obj, mat2str(size(F)));
            end
            P = zeros(n, 0);
            if count >= 2 && ~isempty(outs{2})
                G = ypea.Problem.batch_rows(double(outs{2}), n, "constraint");
                G(isnan(G)) = Inf;
                P = max(G, 0);
            end
            if count >= 3 && ~isempty(outs{3})
                H = ypea.Problem.batch_rows(double(outs{3}), n, "equality");
                P = [P, obj.equality_parts(H)];
            end
        end

        function p = equality_parts(obj, h)
            % violation of each equality: max(|h| - (atol + rtol * scale), 0), NaN as Inf
            m = size(h, 2);
            scale = obj.equality_scale;
            if isscalar(scale)
                scale = repmat(scale, 1, m);
            elseif numel(scale) ~= m
                error("ypea:objective", "equality_scale has %d entries, but the objective returned %d equality constraints.", ...
                    numel(scale), m);
            end
            p = max(abs(h) - (obj.equality_atol + obj.equality_rtol * scale), 0);
            p(isnan(h)) = Inf;
        end
    end

    methods (Static, Access = private)
        function list = var_list(vars)
            if isempty(vars)
                error("ypea:problem", "vars must be a variable or a list of variables.");
            end
            if iscell(vars)
                list = vars(:)';
            else
                list = cell(1, numel(vars));
                for k = 1:numel(vars)
                    list{k} = vars(k);
                end
            end
            for k = 1:numel(list)
                if ~isa(list{k}, "ypea.Variable")
                    error("ypea:problem", "vars must hold ypea variables, got a %s.", class(list{k}));
                end
            end
        end

        function G = batch_rows(G, n, what)
            if isvector(G) && numel(G) == n && size(G, 1) ~= n
                G = G(:);
            end
            if size(G, 1) ~= n
                error("ypea:objective", "Vectorized %s values must have %d rows, got size %s.", what, n, mat2str(size(G)));
            end
        end
    end
end
