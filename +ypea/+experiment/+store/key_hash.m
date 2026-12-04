function h = key_hash(data)
%KEY_HASH A stable hash of plain data: its JSON text with sorted field names, SHA-256,
%   the first 16 hex digits.
d = sha256(jsonencode(sorted_fields(ypea.internal.plain(data))));
h = string(lower(reshape(dec2hex(d(1:8), 2)', 1, [])));
end

function x = sorted_fields(x)
if isstruct(x) && isscalar(x)
    x = orderfields(x);
    names = fieldnames(x);
    for k = 1:numel(names)
        x.(names{k}) = sorted_fields(x.(names{k}));
    end
elseif iscell(x)
    x = cellfun(@sorted_fields, x, "UniformOutput", false);
end
end
