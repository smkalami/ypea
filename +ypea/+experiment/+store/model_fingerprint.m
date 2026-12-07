function h = model_fingerprint(problem)
%MODEL_FINGERPRINT A stable hash of a problem's model, so a stored run is not reused after
%   the model changes.
%   h = ypea.experiment.store.model_fingerprint(problem) covers the variables (types,
%   shapes, bounds and other settings), the sense, the number of objectives, the optimum,
%   and the objective's outputs at three fixed points, which also catches a change in data
%   the objective reads. A noisy objective gives different outputs each time: then only
%   the structure counts, so its runs can still be resumed.
vars = cell(1, numel(problem.vars));
for k = 1:numel(problem.vars)
    v = problem.vars{k};
    settings = struct();
    names = sort(properties(v));
    for j = 1:numel(names)
        settings.(names{j}) = v.(names{j});
    end
    vars{k} = {class(v), settings};
end
structure = struct("vars", {vars}, "sense", problem.sense, "n_obj", problem.n_obj, ...
    "optimum", problem.optimum);
d = problem.code_size;
codes = {repmat(0.25, 1, d), repmat(0.5, 1, d), linspace(0.1, 0.9, d)};
try
    first = outputs(problem, codes);
    second = outputs(problem, codes);
    if isequaln(first, second)
        structure.outputs = first;
    else
        structure.outputs = [];
    end
catch
    structure.outputs = [];  % an objective that fails at these points is still identified by its structure
end
h = ypea.experiment.store.key_hash(structure);
end

function out = outputs(problem, codes)
out = cell(1, numel(codes));
for k = 1:numel(codes)
    [f, v] = problem.evaluate(problem.decode_one(codes{k}));
    out{k} = {round(double(f), 12), round(double(v), 12)};
end
end
