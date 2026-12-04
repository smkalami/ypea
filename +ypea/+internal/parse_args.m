function opts = parse_args(args, positional, defaults, context)
%PARSE_ARGS Read leading positional values, then name-value pairs.
%   opts = parse_args(args, positional, defaults, context) starts from the
%   struct defaults. The first values of the cell array args fill the fields
%   named in positional (a string array), in order, until a value is a
%   text. The rest are name-value pairs. An unknown name is an error. context names the caller in error messages.

opts = defaults;
names = string(fieldnames(defaults));
k = 1;
p = 1;
while k <= numel(args) && p <= numel(positional) && ~is_name(args{k}, names)
    opts.(positional(p)) = args{k};
    k = k + 1;
    p = p + 1;
end
rest = args(k:end);
if mod(numel(rest), 2) ~= 0
    error("ypea:arguments", "%s: settings must come in name-value pairs.", context);
end
for j = 1:2:numel(rest)
    name = rest{j};
    if ~(ischar(name) || (isstring(name) && isscalar(name)))
        error("ypea:arguments", "%s: expected a setting name, got a %s.", context, class(name));
    end
    name = string(name);
    if ~any(names == name)
        error("ypea:unknownSetting", "%s has no setting named ""%s"". Settings: %s.", ...
            context, name, strjoin(names, ", "));
    end
    opts.(name) = rest{j + 1};
end
end

function tf = is_name(value, ~)
% no positional setting is text, so a text starts the name-value pairs (a wrong name is then an error)
tf = ischar(value) || (isstring(value) && isscalar(value));
end
