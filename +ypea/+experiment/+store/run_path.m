function p = run_path(output, label, problem, run)
%RUN_PATH The file of one run: <output>/runs/<label>/<problem>/run_<run>.json (run from 0).
p = fullfile(string(output), "runs", ypea.experiment.store.safe_name(label), ...
    ypea.experiment.store.safe_name(problem), sprintf("run_%d.json", run));
end
