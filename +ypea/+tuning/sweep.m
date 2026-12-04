function rep = sweep(algorithm, settings, problems, varargin)
%SWEEP Run several settings of one algorithm on problems and return the report.
%   rep = ypea.tuning.sweep(@ypea.DE, settings, problems, runs=30, n=[], fixed=struct(), seed=0, ...)
%
%   settings is one of
%     - a struct whose fields list the values of each setting (a grid: every
%       combination runs), for example struct("crossover_prob", [0.1 0.5 0.9]),
%     - a cell array of structs, each one setting,
%     - a ypea.tuning.Space (or a struct of name to ypea.tuning.Param, or empty
%       for the built-in space) with n random settings drawn from it, labeled
%       "<name> 1", "<name> 2" and so on. The report's metadata holds the
%       settings of each label.
%   fixed   settings shared by every run, for example struct("pop_size", 50)
%   seed    seed of the runs, and of the random settings
%   Other name-value arguments (max_nfe, n_jobs, output and so on) go to
%   ypea.experiment.Experiment, so a sweep is parallel and resumable like any
%   experiment. Returns a ypea.experiment.Report.
make = as_handle(algorithm);
runs = 30;
if ~isempty(varargin) && isnumeric(varargin{1})
    runs = varargin{1};
    varargin = varargin(2:end);
end
o = struct("n", [], "fixed", struct(), "seed", 0);
rest = {};
for k = 1:2:numel(varargin)
    name = string(varargin{k});
    if any(name == ["n", "fixed", "seed", "runs"])
        o.(name) = varargin{k + 1};
    else
        rest = [rest, varargin(k:k + 1)]; %#ok<AGROW>
    end
end
if isfield(o, "runs")
    runs = o.runs;
end
fixed = o.fixed;
common = [{"runs", runs, "seed", o.seed}, rest];
fixed_names = string(fieldnames(fixed))';
is_grid = isstruct(settings) && ~isempty(fieldnames(settings)) && ~all(structfun(@(v) isa(v, "ypea.tuning.Param"), settings));
if is_grid
    grid = settings;
    for k = fixed_names
        grid.(k) = {fixed.(k)};
    end
    exp = ypea.experiment.Experiment.sweep(make, grid, problems, common{:});
elseif iscell(settings)
    list = cell(1, numel(settings));
    for k = 1:numel(settings)
        s = fixed;
        names = fieldnames(settings{k});
        for j = 1:numel(names)
            s.(names{j}) = settings{k}.(names{j});
        end
        list{k} = s;
    end
    exp = ypea.experiment.Experiment.sweep(make, list, problems, common{:});
elseif isempty(settings) || isstruct(settings) || isa(settings, "ypea.tuning.Space")
    if ~(isnumeric(o.n) && isscalar(o.n) && o.n >= 1 && o.n == round(o.n))
        error("ypea:settings", "random settings need n, a positive integer");
    end
    sp = as_space(make, settings).without(fixed_names);
    rng = ypea.Rng(ypea.derive_seed(o.seed, 1));  % the same sampling stream as tune
    drawn = new_configs(make, sp, fixed, struct(), rng, o.n, containers.Map());
    algorithms = cell(1, numel(drawn));
    labels = strings(1, numel(drawn));
    for k = 1:numel(drawn)
        args = settings_args(fixed, drawn{k}{1});
        algorithms{k} = make(args{:});
        labels(k) = algorithms{k}.short_name + " " + k;
    end
    exp = ypea.experiment.Experiment(algorithms, problems, common{:}, "labels", labels);
else
    error("ypea:settings", "settings must be a struct of value lists, a cell of structs, a Space or empty");
end
rep = exp.run().report();
end
