function v = field_or(s, name, default)
% s.(name), or default when s has no such field
if isfield(s, name)
    v = s.(name);
else
    v = default;
end
end
