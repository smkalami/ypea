function space = resolve_space(alg, problem)
%RESOLVE_SPACE The search space of a run: "encoded" or "native".
%   space = ypea.operators.resolve_space(alg, problem) gives alg.space when it is
%   "encoded" or "native". With "auto": native when the settings ask for native
%   operators (operators, or a native crossover or mutation), encoded when they ask
%   for code operators, and otherwise native exactly when every variable of the
%   problem is a permutation, selection or partition type.
space = string(alg.space);
if space ~= "auto"
    return
end
if isprop(alg, "operators") && ~isempty(alg.operators) && ~isempty(fieldnames(alg.operators))
    space = "native";
    return
end
spaces = strings(1, 0);
names = ["crossover", "mutation"];
for k = 1:numel(names)
    if isprop(alg, names(k)) && ~isempty(alg.(names(k)))
        spaces(end + 1) = alg.(names(k)).space; %#ok<AGROW>
    end
end
if any(spaces == "native")
    space = "native";
    return
end
if any(spaces == "code")
    space = "encoded";
    return
end
ordering = ["ypea.Permutation", "ypea.Selection", "ypea.BinarySelection", "ypea.Partition", "ypea.BinaryPartition"];
classes = string(cellfun(@class, problem.vars, "UniformOutput", false));
if ~isempty(classes) && all(ismember(classes, ordering))
    space = "native";
else
    space = "encoded";
end
end
