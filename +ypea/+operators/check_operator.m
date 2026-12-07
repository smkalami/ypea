function check_operator(op, kind, space, problem)
%CHECK_OPERATOR Check that op is a kind ("crossover" or "mutation") operator that fits.
%   ypea.operators.check_operator(op, kind, space, problem) checks the
%   algorithm's space ("auto", "encoded" or "native") and, when given, the problem.
%   An empty op passes.
if isempty(op)
    return
end
if kind == "mutation"
    base = "ypea.operators.Mutation";
    example = "PolynomialMutation()";
else
    base = "ypea.operators.Crossover";
    example = "SBX()";
end
if ~isa(op, base) || ~isscalar(op)
    error("ypea:settings", "%s must be a %s (for example ypea.operators.%s) or empty, got a %s.", ...
        kind, base, example, class(op));
end
if op.space == "native" && space == "encoded"
    error("ypea:settings", "%s works on native values, so it needs space=""native"" or ""auto"".", op.describe());
end
if op.space == "code" && space == "native"
    error("ypea:settings", "%s works on the [0, 1] codes, so it needs space=""encoded"" or ""auto"".", op.describe());
end
if op.space == "native" && nargin >= 4 && ~isempty(problem)
    classes = cellfun(@class, problem.vars, "UniformOutput", false);
    if ~any(ismember(string(classes), op.types))
        error("ypea:settings", "%s applies to %s variables, and this problem has none.", ...
            op.describe(), strjoin(op.types, ", "));
    end
end
end
