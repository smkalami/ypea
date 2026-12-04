function rec = run_task(task)
% Solve one run of an experiment and save it. Returns the record when the experiment keeps
% its runs in memory, and [] when it was written to its file (so a large experiment does
% not fill the memory). The record is the plain data that jsondecode gives back.
alg = task.algorithm;
problem = task.problem;
result = alg.solve(problem, seed=task.seed);
cp = [];
ind = task.indicators;
if ~isempty(task.checkpoints) && isempty(ind)
    values = result.history.at_nfe(task.checkpoints);
    err = [];
    if ~isempty(problem.optimum)
        err = abs(values - problem.optimum);
    end
    cp = struct("nfe", task.checkpoints, "obj_value", values, "error", err);
elseif ~isempty(task.checkpoints)
    h = result.history;
    n = numel(task.checkpoints);
    igd = cell(1, n);
    hv = cell(1, n);
    for k = 1:n
        mask = h.front_mask(task.checkpoints(k));
        at = front_indicators(ind, h.trace_obj_value(mask, :), h.trace_violation(mask));
        igd{k} = at.igd;
        hv{k} = at.hypervolume;
    end
    cp = struct("nfe", task.checkpoints, "igd", {igd}, "hypervolume", {hv});
end
rec = struct("key", task.key, "settings", task.settings, "label", task.label, "problem", problem.name, ...
    "run", task.run, "sense", problem.sense, "optimum", problem.optimum, "checkpoints", cp, ...
    "result", result.to_dict());
if ~isempty(ind)
    rec.indicators = front_indicators(ind, result.front.obj_values, result.front.violations);
end
if isempty(task.path)
    rec = jsondecode(jsonencode(ypea.internal.plain(rec)));
else
    ypea.experiment.store.write_json(task.path, rec);
    rec = [];
end
end
