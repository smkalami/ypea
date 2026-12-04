function rec = read_run(path, key)
%READ_RUN The run stored at path, or [] if it is missing, unreadable or has another key.
rec = [];
if ~isfile(path)
    return
end
try
    r = ypea.experiment.store.read_json(path);
catch
    return
end
if nargin >= 2 && ~isempty(key) && ~(isfield(r, "key") && string(r.key) == string(key))
    return
end
rec = r;
end
