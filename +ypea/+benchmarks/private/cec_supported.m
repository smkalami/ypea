function tf = cec_supported(suite, f, dim)
%CEC_SUPPORTED True if the C code defines function f at dimension dim and the data exists.
persistent names
if isempty(names)
    names = struct();
end
t = cec_table(suite);
tf = false;
if ~(isscalar(f) && isnumeric(f) && f == round(f) && f >= 1 && f <= numel(t.table)) ...
        || ~(isscalar(dim) && isnumeric(dim) && any(dim == t.dims)) || t.undefined(f, dim)
    return
end
if ~isfield(names, suite)
    w = whos("-file", cec_file(suite));
    names.(suite) = string({w.name});
end
tf = all(ismember(string(cec_keys(f, dim, t.table{f})), names.(suite)));
end
