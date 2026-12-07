function res = tune(algorithm, problems, budget, varargin)
%TUNE Tune the settings of an algorithm by iterated racing, as in irace.
%   res = ypea.tuning.tune(@ypea.DE, problems, budget, space=[], max_nfe_per_run=10000,
%                          fixed=struct(), seed=0, n_jobs=1, first_test=5, alpha=0.05, output="")
%
%   algorithm   the algorithm class, as a function handle (@ypea.DE) or a name
%   problems    a cell (or array) of single-objective ypea.Problem objects with
%               unique names. Each tuning instance is a problem with a fresh seed.
%               Use other problems (or other shifts and rotations) to test the result.
%   budget      total number of runs (one run is one algorithm run on one instance)
%   space       a ypea.tuning.Space, a struct of name to ypea.tuning.Param, or
%               empty for the built-in space, ypea.tuning.Space(algorithm)
%   max_nfe_per_run  evaluation budget of each run (empty keeps the algorithm's limits)
%   fixed       a struct of settings that are not tuned (removed from the space)
%   seed        the same seed gives the same result, for any n_jobs
%   n_jobs      number of parallel workers. Above 1 the runs use parfor, which
%               needs the Parallel Computing Toolbox. Without it they run one by
%               one, with the same result.
%   first_test  number of instances before the first elimination test (at least 2)
%   alpha       significance level of the Friedman test and of the Holm post hoc tests
%   output      folder for one file per run. A repeated call with the same arguments
%               reads finished runs instead of running them again, so an interrupted
%               tuning resumes.
%
%   Each run is scored by its error when the problem has an optimum, otherwise by
%   its objective value (negated for maximization). Infeasible results rank after
%   feasible ones. Within an instance the settings are ranked, and the ranks feed
%   the Friedman test.
%
%   The schedule follows irace (Lopez-Ibanez et al. 2016) with the F-Race of
%   Birattari et al. (2002): about 2 + log2(d) iterations for d tuned parameters,
%   each with an equal share of the remaining budget. Iteration j races
%   share / (first_test + min(5, j)) settings. After first_test instances a
%   Friedman test runs after every instance, and when it is significant, every
%   setting that the post hoc test (each setting against the best one, Holm
%   corrected, see ypea.experiment.stats.posthoc) finds worse is dropped. irace
%   uses Conover's post hoc test here. A race ends at 2 + log2(d) survivors or
%   when its share is used. The survivors (elites) go on to the next race with
%   their results, and new settings are sampled around them: a parent is chosen
%   with a probability that falls linearly with its rank, numbers come from a
%   truncated normal distribution whose width shrinks each iteration, and
%   categories from probabilities that move toward the parent's value. Elites
%   cannot be dropped before the new settings have seen the instances that the
%   elites have seen. Returns a ypea.tuning.TuneResult.
o = ypea.internal.parse_args(varargin, string.empty, struct("space", [], "max_nfe_per_run", 10000, ...
    "fixed", struct(), "seed", 0, "n_jobs", 1, "first_test", 5, "alpha", 0.05, "output", ""), ...
    "ypea.tuning.tune");
make = as_handle(algorithm);
fixed = o.fixed;
if iscell(problems)
    problems = [problems{:}];
end
if any([problems.n_obj] > 1)
    error("ypea:settings", "tune races single-objective problems only: it compares one final value per run. " + ...
        "Turn a problem into one objective with ypea.scalarize, or compare settings with " + ...
        "ypea.tuning.sweep, whose report gives IGD and hypervolume");
end
names = string({problems.name});
if isempty(names) || numel(unique(names)) ~= numel(names)
    error("ypea:settings", "problem names must be unique, got %s", strjoin(names, ", "));
end
check_int(budget, "budget", 1);
check_int(o.n_jobs, "n_jobs", 1);
check_int(o.first_test, "first_test", 2);
first_test = o.first_test;
alpha = o.alpha;
ypea.internal.check(alpha > 0 && alpha < 1, "alpha must be in (0, 1)");
sp = as_space(make, o.space);
sp = sp.without(string(fieldnames(fixed))');
d = numel(fieldnames(sp.params));
if d == 0
    error("ypea:settings", "nothing to tune: the space is empty after removing the fixed settings");
end
n_iter = floor(2 + log2(d));
n_min = n_iter;
budget_settings = struct();
if ~isempty(o.max_nfe_per_run)
    budget_settings.max_nfe = o.max_nfe_per_run;
end
workers = 0;  % parfor runs the loop one by one with 0 workers, and also without the toolbox
if o.n_jobs > 1 && ~isempty(ver("parallel")) && license("test", "Distrib_Computing_Toolbox")
    workers = o.n_jobs;
    if isempty(gcp("nocreate"))  % a pool of n_jobs workers, not MATLAB's default size
        pool = parpool(workers);
        cleanup = onCleanup(@() delete(pool)); %#ok<NASGU>
    end
end
output = string(o.output);
% with an output folder, stored runs are recognized by the model too (a few evaluations each)
models_ = cell(1, numel(problems));
if strlength(output) > 0
    for q = 1:numel(problems)
        models_{q} = ypea.experiment.store.model_fingerprint(problems(q));
    end
end

inst_rng = ypea.Rng(ypea.derive_seed(o.seed, 0));  % the instances, the same for every setting
rng = ypea.Rng(ypea.derive_seed(o.seed, 1));       % the sampled settings
instances = zeros(0, 2);  % (problem index, run seed)
configs = {};
models = {};
F = [];             % F(c, k), V(c, k): the result of setting c on instance k
V = [];
done = false(0, 0);
seen = containers.Map();

    function inst = instance(k)
        while size(instances, 1) < k
            perm = inst_rng.permutation(numel(problems));
            run_seeds = inst_rng.integers(0, 2^32, 1, numel(problems));
            instances = [instances; perm(:), run_seeds(:)]; %#ok<AGROW>
        end
        inst = instances(k, :);
    end

    function run(pairs)
        n_runs = size(pairs, 1);
        tasks = cell(1, n_runs);
        for q = 1:n_runs
            pi_ = instance(pairs(q, 2));
            settings = merged(fixed, configs{pairs(q, 1)}, budget_settings);
            key = ypea.experiment.store.key_hash(struct("algorithm", func2str(make), "settings", settings, ...
                "problem", names(pi_(1)), "seed", pi_(2), "model", models_{pi_(1)}));
            path = "";
            if strlength(output) > 0
                path = fullfile(output, "runs", key + ".json");
            end
            tasks{q} = struct("make", make, "args", {settings_args(settings)}, "settings", settings, ...
                "problem", problems(pi_(1)), "seed", pi_(2), "path", path, "key", key);
        end
        fv = run_all(tasks, workers);
        for q = 1:n_runs
            F(pairs(q, 1), pairs(q, 2)) = fv(q, 1);
            V(pairs(q, 1), pairs(q, 2)) = fv(q, 2);
            done(pairs(q, 1), pairs(q, 2)) = true;
        end
    end

    function [alive, step, used] = race(alive, protected, n_old, share)
        used = 0;
        step = 0;
        while true
            need = zeros(0, 2);
            for a = alive
                if ~(a <= size(done, 1) && step + 1 <= size(done, 2) && done(a, step + 1))
                    need(end + 1, :) = [a, step + 1]; %#ok<AGROW>
                end
            end
            if used + size(need, 1) > share
                break
            end
            run(need);
            used = used + size(need, 1);
            step = step + 1;
            if step >= first_test
                fr = ypea.experiment.stats.friedman(rank_matrix(F, V, alive, step));
                if ~isempty(fr.p) && fr.p < alpha  % empty with a single setting left
                    [~, best] = min(fr.ranks);
                    holm = ypea.experiment.stats.posthoc(fr.ranks, step, best).holm;
                    worse = holm < alpha & ~(ismember(alive, protected) & step < n_old);
                    alive = alive(~worse);
                end
                if numel(alive) <= n_min
                    break
                end
            end
        end
    end

elites = zeros(1, 0);
history = struct("iteration", {}, "new", {}, "settings", {}, "instances", {}, "runs", {}, ...
    "survivors", {}, "elites", {}, "mean_ranks", {});
used = 0;
n_seen = 0;
j = 0;
while true
    j = j + 1;
    share = (budget - used) / max(1, n_iter - j + 1);
    n_new = floor(share / (first_test + min(5, j))) - numel(elites);
    if j == 1 && n_new < 2
        error("ypea:settings", "budget %d is too small: the first race needs at least %d runs", ...
            budget, 2 * (first_test + 1) * n_iter);
    end
    if n_new < 1
        if budget - used > budget / 4  % irace stops here too, but silently losing a quarter is a surprise
            warning("ypea:tune", "tuning stopped with %d of %d runs unused: the remaining budget cannot race " + ...
                "more settings than the %d elites. Raise the budget or tune fewer settings.", ...
                budget - used, budget, numel(elites));
        end
        break
    end
    parents = cell(1, numel(elites));
    for e = 1:numel(elites)
        parents{e} = {configs{elites(e)}, models{elites(e)}};
    end
    new = new_configs(make, sp, fixed, budget_settings, rng, n_new, seen, parents, j, n_iter, d);
    if isempty(new)
        break
    end
    for t = 1:numel(new)
        configs{end + 1} = new{t}{1}; %#ok<AGROW>
        models{end + 1} = new{t}{2}; %#ok<AGROW>
    end
    alive = [elites, numel(configs) - numel(new) + 1:numel(configs)];
    n_start = numel(alive);
    [alive, step, used_j] = race(alive, elites, n_seen, min(share, budget - used));
    if step == 0
        break
    end
    used = used + used_j;
    n_seen = max(n_seen, step);
    mean_ranks = ypea.experiment.stats.friedman(rank_matrix(F, V, alive, step)).ranks;
    [~, order] = sort(mean_ranks);  % stable: earlier settings win ties
    order = order(1:min(n_min, end));
    elites = alive(order);
    history(end + 1) = struct("iteration", j, "new", numel(new), "settings", n_start, "instances", step, ...
        "runs", used_j, "survivors", numel(alive), "elites", {[configs{elites}]}, ...
        "mean_ranks", mean_ranks(order)); %#ok<AGROW>
    if used_j == 0
        break
    end
end
if isempty(elites)
    error("ypea:settings", "the budget allowed no complete race");
end
res = ypea.tuning.TuneResult(make, configs{elites(1)}, [configs{elites}], history, used, fixed, ...
    o.max_nfe_per_run, budget);
if strlength(output) > 0
    ypea.experiment.store.write_json(fullfile(output, "tune.json"), res.to_dict());
end
end

function fv = run_all(tasks, workers)
% the runs of tasks, [f, v] per row; parfor runs them one by one with 0 workers or without the toolbox
fv = zeros(numel(tasks), 2);
parfor (t = 1:numel(tasks), workers)
    fv(t, :) = run_one(tasks{t});
end
end

function R = rank_matrix(F, V, alive, steps)
% ranks (1 is best) of the alive settings, one row per instance
R = zeros(steps, numel(alive));
for k = 1:steps
    R(k, :) = ranks(F(alive, k)', V(alive, k)');
end
end

function r = ranks(f, v)
% feasible results by f, then infeasible ones by violation; ties share their average rank
f(isnan(f)) = Inf;
feas = v <= 0;
r = zeros(size(f));
if any(feas)
    r(feas) = ypea.experiment.stats.rankdata(f(feas));
end
if any(~feas)
    r(~feas) = sum(feas) + ypea.experiment.stats.rankdata(v(~feas));
end
end

function s = merged(varargin)
s = struct();
for k = 1:nargin
    names = fieldnames(varargin{k});
    for j = 1:numel(names)
        s.(names{j}) = varargin{k}.(names{j});
    end
end
end

function check_int(v, name, low)
if ~(isnumeric(v) && isscalar(v) && v == round(v) && v >= low)
    error("ypea:settings", "%s must be an integer >= %d", name, low);
end
end
