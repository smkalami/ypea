function [meta, records] = load(output)
%LOAD Metadata and run records of an output folder, in the order of the metadata.
%   records is a cell array of run structs. Only runs made with the settings in
%   the metadata count. The per-iteration history is dropped, because reports
%   use only the trace.
meta = ypea.experiment.store.read_json(fullfile(string(output), "metadata.json"));
labels = string(meta.labels);
items = as_cell(meta.problems);
problems = strings(1, numel(items));
for q = 1:numel(items)
    problems(q) = string(items{q}.name);
end
records = {};
% keys is a JSON object keyed by label, then by problem, written in sorted key order
% (containers.Map). jsondecode changes the keys into valid field names but keeps their
% order, so each key is found by its place in the sorted list.
label_fields = fieldnames(meta.keys);
[~, label_place] = sort(cellstr(labels));
problem_order = sort(cellstr(problems));
for a = 1:numel(labels)
    by_problem = meta.keys.(label_fields{label_place == a});
    problem_fields = fieldnames(by_problem);
    for q = 1:numel(problems)
        keys = string(by_problem.(problem_fields{strcmp(problem_order, problems(q))}));
        for i = 1:numel(keys)
            rec = ypea.experiment.store.read_run(ypea.experiment.store.run_path(output, labels(a), problems(q), i - 1), keys(i));
            if ~isempty(rec)
                if isfield(rec.result, "history")
                    rec.result = rmfield(rec.result, "history");
                end
                records{end + 1} = rec; %#ok<AGROW>
            end
        end
    end
end
end

function c = as_cell(x)
% a JSON list as a cell array (jsondecode gives a struct array when the items share fields)
if isstruct(x)
    c = num2cell(x);
else
    c = x;
end
end
