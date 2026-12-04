function args = settings_args(varargin)
% name, value pairs of several settings structs, later structs overriding earlier ones
merged = struct();
for k = 1:nargin
    s = varargin{k};
    names = fieldnames(s);
    for j = 1:numel(names)
        merged.(names{j}) = s.(names{j});
    end
end
names = fieldnames(merged);
args = cell(1, 2 * numel(names));
for j = 1:numel(names)
    args{2 * j - 1} = names{j};
    args{2 * j} = merged.(names{j});
end
end
