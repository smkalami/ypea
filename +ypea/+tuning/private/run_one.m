function fv = run_one(task)
% One tuning run: [f, v] with f the error or the objective (smaller is better) and v the
% violation. task is a struct with make, args (name, value pairs), settings, problem,
% seed, path and key. A stored run with the same key is read instead of run again.
if strlength(task.path) > 0
    rec = ypea.experiment.store.read_run(task.path, task.key);
    if ~isempty(rec)
        fv = [number(rec.f), number(rec.v)];
        return
    end
end
problem = task.problem;
r = task.make(task.args{:}).solve(problem, seed=task.seed);
if ~isempty(r.error)
    f = r.error;
elseif problem.sense == "max"
    f = -r.best.obj_value;
else
    f = r.best.obj_value;
end
if isnan(f)
    f = Inf;
end
v = r.best.violation;
if v > 0 && ~isempty(r.constraint_scale)  % raw units, since each run has its own scales
    [~, v] = problem.evaluate(r.best.solution);
end
fv = [double(f), double(v)];
if strlength(task.path) > 0
    ypea.experiment.store.write_json(task.path, struct("key", task.key, "f", f, "v", v, ...
        "settings", task.settings, "problem", problem.name, "seed", task.seed));
end
end

function x = number(x)
% JSON keeps Inf and NaN as text
if ischar(x) || isstring(x)
    x = str2double(x);
end
end
