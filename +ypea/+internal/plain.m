function out = plain(x)
%PLAIN Plain data for JSON: numbers, text, logical values, structs and lists.
%   Non-finite numbers become the text "inf", "-inf" or "nan" (JSON has no
%   Inf or NaN), as Python's Result.to_dict writes them. A matrix with
%   non-finite values becomes a list of rows. A struct array becomes a list
%   of structs, a containers.Map a JSON object, a function its text, and
%   any other object its describe()
%   text or its class name.
if isstruct(x)
    if isscalar(x)
        out = struct();
        names = fieldnames(x);
        for k = 1:numel(names)
            out.(names{k}) = ypea.internal.plain(x.(names{k}));
        end
    else
        out = arrayfun(@(s) ypea.internal.plain(s), x(:)', "UniformOutput", false);
    end
elseif iscell(x)
    out = cellfun(@(v) ypea.internal.plain(v), x, "UniformOutput", false);
elseif isstring(x)
    if isscalar(x)
        out = char(x);
    else
        out = cellstr(x);
    end
elseif ischar(x) || islogical(x)
    out = x;
elseif isnumeric(x)
    out = double(x);
    if all(isfinite(out(:)))
        return
    end
    if isscalar(out)
        out = number(out);
    elseif isvector(out)
        out = arrayfun(@number, out(:)', "UniformOutput", false);
    else
        out = arrayfun(@(i) arrayfun(@number, out(i, :), "UniformOutput", false), (1:size(out, 1))', ...
            "UniformOutput", false);
    end
elseif isa(x, "containers.Map")  % a JSON object with any text as keys
    out = containers.Map("KeyType", "char", "ValueType", "any");
    keys = x.keys();
    for k = 1:numel(keys)
        out(keys{k}) = ypea.internal.plain(x(keys{k}));
    end
elseif isa(x, "function_handle")
    out = func2str(x);
elseif isobject(x) && ismethod(x, "describe")
    out = char(x.describe());
else
    out = class(x);
end
end

function v = number(x)
if isfinite(x)
    v = x;
elseif isnan(x)
    v = 'nan';
elseif x > 0
    v = 'inf';
else
    v = '-inf';
end
end
