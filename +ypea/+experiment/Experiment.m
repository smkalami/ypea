classdef Experiment < handle
    %EXPERIMENT Run every algorithm on every problem several times, save each run, and report.
    %   exp = ypea.experiment.Experiment(algorithms, problems, runs=30, max_nfe=[], ...
    %       max_iter=[], seed=0, n_jobs=1, output=[], ...
    %       checkpoints=[], labels=[])
    %
    %   algorithms  A cell array of algorithms, labeled by their short_name
    %               (repeated names get " (2)", " (3)" and so on), or by labels=
    %               (a string array, one label per algorithm). A struct also works:
    %               its field names are the labels.
    %   problems    A cell array of problems. Problem names must be unique.
    %   runs        Number of runs of each algorithm on each problem.
    %   max_nfe, max_iter
    %               The budget of every run. If either is given, both replace the
    %               limits of each algorithm (a copy is made, the caller's objects
    %               are not changed). If both are empty, each algorithm keeps its own.
    %   seed        Base seed, an integer from 0 to 2^32 - 1.
    %               Run i of each algorithm on each problem gets its own seed, made
    %               from the base seed, stable hashes of the label and the problem
    %               name, and i, so a result does not depend on n_jobs, on the order
    %               of the algorithms or problems, or on which of them are included.
    %   n_jobs      With more than 1, runs go to a parallel pool (parfor) of at most
    %               n_jobs workers when the Parallel Computing Toolbox is installed,
    %               and run one after another otherwise. Results are the same.
    %   output      Folder for the run files and metadata.json. With [], results
    %               stay in memory.
    %   checkpoints Fractions of max_nfe at which the best objective value (and the
    %               error, when the problem has an optimum) is recorded. [] gives the
    %               CEC 2017 rule, ypea.experiment.CEC_CHECKPOINTS. Runs without an
    %               evaluation budget record only their final values. With several
    %               objectives the checkpoints hold IGD and hypervolume instead.
    %
    %   Several objectives: each run also stores the IGD and hypervolume of its final
    %   front and of its front at each checkpoint. The problem needs
    %   info.pareto_front or info.ref_point.
    %
    %   Each run file holds result.to_dict(), the checkpoint values, the problem
    %   sense and a run key. The key is a hash of the algorithm class and settings,
    %   the problem name, the budget, the run seed and the checkpoints. run() skips
    %   runs whose file has the same key, so a stopped experiment resumes, and a
    %   changed setting is run again.
    %
    %   Example:
    %       exp = ypea.experiment.Experiment({ypea.PSO(), ypea.DE()}, problems, ...
    %           runs=30, max_nfe=100000, output="results/my-study");
    %       exp.run();
    %       report = exp.report();     % or ypea.experiment.Report.load("results/my-study")
    %       report.table(baseline="DE").to_latex("table.tex");
    %       report.save_html();

    properties (SetAccess = private)
        algorithms   % the caller's algorithms, a cell array
        labels       % their labels, a string row
        problems     % a cell array of problems
        runs  % runs of each algorithm on each problem
        max_nfe  % evaluation budget of every run, or [] to keep each algorithm's own
        max_iter  % iteration limit of every run, or [] to keep each algorithm's own
        seed  % base seed of the run seeds
        n_jobs  % parallel workers (parfor), 1 for one run after another
        output  % folder of the run files and metadata.json, or [] to keep results in memory
        checkpoints  % fractions of max_nfe at which values are recorded
    end

    properties (Access = private)
        algs         % copies with the budget of the experiment
        records      % in memory runs (containers.Map), when output is empty
        indicators   % per problem: the indicator setup, or [] for one objective
        meta = []
    end

    methods
        function obj = Experiment(algorithms, problems, varargin)
            o = ypea.internal.parse_args(varargin, "runs", struct("runs", 30, "max_nfe", [], "max_iter", [], ...
                "seed", 0, "n_jobs", 1, "output", [], "checkpoints", [], "labels", []), ...
                "ypea.experiment.Experiment");
            [obj.algorithms, obj.labels] = label_algorithms(algorithms, o.labels);
            if iscell(problems)
                obj.problems = problems(:)';
            else
                obj.problems = num2cell(problems(:)');
            end
            check = @ypea.internal.check;
            check(~isempty(obj.algorithms) && all(cellfun(@(a) isa(a, "ypea.Algorithm"), obj.algorithms)), ...
                "algorithms must be a non-empty list of ypea algorithms");
            check(~isempty(obj.problems) && all(cellfun(@(p) isa(p, "ypea.Problem"), obj.problems)), ...
                "problems must be a non-empty list of ypea problems");
            names = obj.problem_names();
            check(numel(unique(names)) == numel(names), "problem names must be unique, got " + strjoin(names, ", "));
            check(numel(unique(lower(arrayfun(@ypea.experiment.store.safe_name, obj.labels)))) == numel(obj.labels), ...
                "labels must stay unique as folder names, got " + strjoin(obj.labels, ", "));
            check(numel(unique(lower(arrayfun(@ypea.experiment.store.safe_name, names)))) == numel(names), ...
                "problem names must stay unique as folder names, got " + strjoin(names, ", "));
            check(ypea.internal.is_int(o.seed, 0) && o.seed <= 4294967295, "seed must be an integer from 0 to 4294967295");
            check(ypea.internal.is_int(o.runs, 1) && ypea.internal.is_int(o.n_jobs, 1), ...
                "runs and n_jobs must be positive integers");
            obj.runs = o.runs;
            obj.max_nfe = o.max_nfe;
            obj.max_iter = o.max_iter;
            obj.seed = double(o.seed);
            obj.n_jobs = o.n_jobs;
            obj.output = o.output;
            if isempty(o.checkpoints)
                obj.checkpoints = ypea.experiment.CEC_CHECKPOINTS();
            else
                obj.checkpoints = double(o.checkpoints(:)');
            end
            obj.records = containers.Map();
            obj.indicators = cellfun(@indicator_setup, obj.problems, "UniformOutput", false);
            % copies with the budget of the experiment (this also checks the budget)
            obj.algs = cellfun(@(a) obj.with_budget(a), obj.algorithms, "UniformOutput", false);
        end

        function m = metadata(obj)
            %METADATA The settings of the experiment and the release and machine it runs
            %   on, as saved in metadata.json. algorithms and keys are JSON objects keyed by
            %   label (containers.Map), as in Python, and labels lists the labels in order.
            tasks = obj.tasks();
            keys = containers.Map();
            for t = 1:numel(tasks)
                task = tasks{t};
                if ~isKey(keys, char(task.label))
                    keys(char(task.label)) = containers.Map();
                end
                by_problem = keys(char(task.label));
                name = char(task.problem.name);
                if isKey(by_problem, name)
                    by_problem(name) = [by_problem(name), {char(task.key)}];
                else
                    by_problem(name) = {char(task.key)};
                end
            end
            algs_ = containers.Map();
            for a = 1:numel(obj.labels)
                algs_(char(obj.labels(a))) = struct("class", class(obj.algs{a}), "params", obj.algs{a}.params());
            end
            problems_ = cell(1, numel(obj.problems));
            for q = 1:numel(obj.problems)
                p = obj.problems{q};
                item = struct("name", p.name, "sense", p.sense, "optimum", p.optimum, "code_size", p.code_size);
                if p.n_obj > 1
                    item.indicators = indicator_info(obj.indicators{q});
                end
                problems_{q} = item;
            end
            m = struct();
            m.versions = struct("matlab", version);
            m.platform = computer;
            m.machine = computer("arch");
            m.started = char(datetime("now", "TimeZone", "local", "Format", "yyyy-MM-dd'T'HH:mm:ssxxx"));
            m.runs = obj.runs;
            m.max_nfe = obj.max_nfe;
            m.max_iter = obj.max_iter;
            m.seed = obj.seed;
            m.n_jobs = obj.n_jobs;
            m.checkpoints = obj.checkpoints;
            m.labels = cellstr(obj.labels);
            m.algorithms = algs_;
            m.problems = problems_;
            m.keys = keys;
            m = ypea.internal.plain(m);
        end

        function obj = run(obj)
            %RUN Run every missing run, skipping finished ones with the same settings.
            obj.meta = obj.metadata();
            if ~isempty(obj.output)
                ypea.experiment.store.write_json(fullfile(string(obj.output), "metadata.json"), obj.meta);
            end
            tasks = obj.tasks();
            todo = {};
            for t = 1:numel(tasks)
                task = tasks{t};
                if isempty(obj.output)
                    id = record_id(task.label, task.problem.name, task.run);
                    done = isKey(obj.records, id) && string(obj.records(id).key) == task.key;
                else
                    done = ~isempty(ypea.experiment.store.read_run(task.path, task.key));
                end
                if ~done
                    todo{end + 1} = task; %#ok<AGROW>
                end
            end
            n = numel(todo);
            out = cell(1, n);
            if obj.n_jobs > 1 && n > 1 && has_parallel()
                pool = gcp("nocreate");
                if isempty(pool)
                    pool = parpool(min(obj.n_jobs, n));
                    cleanup = onCleanup(@() delete(pool)); %#ok<NASGU>
                end
                parfor (j = 1:n, min(obj.n_jobs, n))
                    out{j} = run_task(todo{j});
                end
            else
                for j = 1:n
                    out{j} = run_task(todo{j});
                end
            end
            if isempty(obj.output)
                for j = 1:n
                    rec = out{j};
                    obj.records(record_id(rec.label, rec.problem, rec.run)) = rec;
                end
            end
        end

        function rep = report(obj)
            %REPORT A ypea.experiment.Report of the stored runs (from the output folder, or from memory).
            if ~isempty(obj.output)
                rep = ypea.experiment.Report.load(obj.output);
                return
            end
            if isempty(obj.meta)
                obj.meta = obj.metadata();
            end
            rep = ypea.experiment.Report(jsondecode(jsonencode(obj.meta)), values(obj.records));
        end

        function tasks = tasks(obj)
            %TASKS Every run of the experiment: label, algorithm, problem, run, seed,
            %   checkpoints, settings, key and file path.
            tasks = {};
            models = cell(1, numel(obj.problems));  % the fingerprint of each problem's model, computed once
            for q = 1:numel(obj.problems)
                models{q} = ypea.experiment.store.model_fingerprint(obj.problems{q});
            end
            for a = 1:numel(obj.labels)
                label = obj.labels(a);
                alg = obj.algs{a};
                nfe = [];
                if ~isempty(alg.max_nfe)
                    nfe = max(1, ypea.internal.round_even(obj.checkpoints * alg.max_nfe));
                end
                for q = 1:numel(obj.problems)
                    p = obj.problems{q};
                    model = models{q};
                    for i = 0:obj.runs - 1
                        [s, seed_info] = obj.run_seed(label, p.name, i);
                        settings = struct("algorithm", class(alg), "params", alg.params(), "problem", p.name, ...
                            "model", model, "max_nfe", obj.max_nfe, "max_iter", obj.max_iter, ...
                            "seed", seed_info, "run", i, "checkpoints", nfe);
                        ind = obj.indicators{q};
                        if ~isempty(ind)  % several objectives only, so single-objective keys stay the same
                            settings.indicators = indicator_info(ind);
                        end
                        settings = ypea.internal.plain(settings);
                        path = [];
                        if ~isempty(obj.output)
                            path = ypea.experiment.store.run_path(obj.output, label, p.name, i);
                        end
                        tasks{end + 1} = struct("label", label, "algorithm", alg, "problem", p, "run", i, ...
                            "seed", s, "checkpoints", nfe, "settings", settings, "indicators", ind, ...
                            "key", ypea.experiment.store.key_hash(settings), "path", path); %#ok<AGROW>
                    end
                end
            end
        end
    end

    methods (Static)
        function exp = sweep(algorithm_class, settings, problems, varargin)
            %SWEEP An experiment over several settings of one algorithm, for tuning studies.
            %   exp = ypea.experiment.Experiment.sweep(@ypea.DE, settings, problems, ...)
            %   settings is a struct whose fields list the values of each setting (every
            %   combination is run), for example struct("F", [0.5 0.8], "CR", 0.9), or a
            %   cell array of structs, one per setting. Labels name the settings that
            %   vary, for example "DE(F=0.5, CR=0.9)". Other name-value arguments go to
            %   Experiment.
            if ~isa(algorithm_class, "function_handle")
                algorithm_class = str2func(string(algorithm_class));
            end
            if isstruct(settings)
                names = string(fieldnames(settings))';
                lists = cell(1, numel(names));
                for k = 1:numel(names)
                    v = settings.(names(k));
                    if ~iscell(v)
                        v = num2cell(v);
                    end
                    lists{k} = v;
                end
                counts = cellfun(@numel, lists);
                shown = names(counts > 1);
                combos = {};
                idx = ones(1, numel(names));
                total = prod(counts);
                for c = 1:total
                    s = struct();
                    for k = 1:numel(names)
                        s.(names(k)) = lists{k}{idx(k)};
                    end
                    combos{end + 1} = s; %#ok<AGROW>
                    % the last setting changes fastest, as in itertools.product
                    for k = numel(names):-1:1
                        idx(k) = idx(k) + 1;
                        if idx(k) <= counts(k)
                            break
                        end
                        idx(k) = 1;
                    end
                end
            else
                combos = settings;
                shown = [];
            end
            algs = cell(1, numel(combos));
            labels = strings(1, numel(combos));
            for c = 1:numel(combos)
                s = combos{c};
                names = string(fieldnames(s))';
                args = cell(1, 2 * numel(names));
                parts = strings(1, 0);
                for k = 1:numel(names)
                    args{2 * k - 1} = names(k);
                    args{2 * k} = s.(names(k));
                    if isempty(shown) && ~isstruct(settings) || any(shown == names(k))
                        parts(end + 1) = names(k) + "=" + value_text(s.(names(k))); %#ok<AGROW>
                    end
                end
                algs{c} = algorithm_class(args{:});
                labels(c) = algs{c}.short_name + "(" + strjoin(parts, ", ") + ")";
            end
            ypea.internal.check(numel(unique(labels)) == numel(labels), "two settings give the same label");
            exp = ypea.experiment.Experiment(algs, problems, varargin{:}, "labels", labels);
        end
    end

    methods (Access = private)
        function names = problem_names(obj)
            names = strings(1, numel(obj.problems));
            for q = 1:numel(obj.problems)
                names(q) = string(obj.problems{q}.name);
            end
        end

        function alg = with_budget(obj, alg)
            alg = copy(alg);
            if ~isempty(obj.max_nfe) || ~isempty(obj.max_iter)
                alg.max_nfe = obj.max_nfe;
                alg.max_iter = obj.max_iter;
            end
            alg.validate();
        end

        function [s, info] = run_seed(obj, label, problem, i)
            % the seed of one run and a plain description of it (part of the run key)
            key = [ypea.experiment.store.name_hash(label), ypea.experiment.store.name_hash(problem), i];
            s = ypea.derive_seed(ypea.derive_seed(ypea.derive_seed(obj.seed, key(1)), key(2)), key(3));
            info = struct("base", obj.seed, "spawn_key", key, "seed", s);
        end
    end
end

function [algs, labels] = label_algorithms(algorithms, given)
if isstruct(algorithms)
    labels = string(fieldnames(algorithms))';
    algs = struct2cell(algorithms)';
    return
end
if ~iscell(algorithms)
    algorithms = num2cell(algorithms);
end
algs = algorithms(:)';
if ~isempty(given)
    labels = string(given(:)');
    ypea.internal.check(numel(labels) == numel(algs), "labels must have one label per algorithm");
    return
end
labels = strings(1, numel(algs));
for a = 1:numel(algs)
    name = string(algs{a}.short_name);
    count = sum(labels(1:a - 1) == name | startsWith(labels(1:a - 1), name + " (")) + 1;
    if count == 1
        labels(a) = name;
    else
        labels(a) = sprintf("%s (%d)", name, count);
    end
end
end

function t = value_text(v)
% a setting value in a label, as Python's str() writes it for numbers and text
if isstring(v) || ischar(v)
    t = string(v);
elseif isnumeric(v) && isscalar(v)
    t = string(v);
elseif islogical(v) && isscalar(v)
    t = string(v);
elseif isnumeric(v)
    t = "[" + strjoin(string(v(:)'), ", ") + "]";
else
    t = string(class(v));
end
end

function id = record_id(label, problem, run)
id = sprintf("%s\n%s\n%d", label, problem, run);
end

function tf = has_parallel()
tf = license("test", "Distrib_Computing_Toolbox") && ~isempty(ver("parallel"));
end

function ind = indicator_setup(problem)
% the minimized true front (or []), reference point, ideal point and scale used for the
% indicators of a multi-objective problem, or [] for one objective
ind = [];
if problem.n_obj == 1
    return
end
m = problem.n_obj;
sign = problem.comparator.sign;
info = problem.info;
front = [];
ref = [];
if isfield(info, "pareto_front")
    front = info.pareto_front;
end
if isfield(info, "ref_point")
    ref = info.ref_point;
end
if isempty(front) && isempty(ref)
    error("ypea:settings", "%s has several objectives: give its true front as info.pareto_front or a " + ...
        "hypervolume reference point as info.ref_point.", problem.name);
end
ideal = zeros(1, m);
scale = ones(1, m);
if ~isempty(front)
    front = sign .* reshape(double(front), [], m);
    ideal = min(front, [], 1);
    nadir = max(front, [], 1);
    scale = nadir - ideal;
    scale(~(nadir > ideal)) = 1;  % an objective with no range is not scaled
end
if isempty(ref)
    ref = ideal + 1.1 * scale;
else
    ref = sign .* reshape(double(ref), 1, m);
end
ind = struct("front", front, "ref_point", ref, "ideal", ideal, "scale", scale, "sign", sign);
end

function info = indicator_info(ind)
front = ind.front;
if isempty(front)
    info = struct("front_points", [], "front_hash", [], "ref_point", ind.ref_point, "ideal", ind.ideal, ...
        "scale", ind.scale);
else
    info = struct("front_points", size(front, 1), "front_hash", ypea.experiment.store.key_hash(front), ...
        "ref_point", ind.ref_point, "ideal", ind.ideal, "scale", ind.scale);
end
end
