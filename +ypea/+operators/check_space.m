function check_space(alg, problem)
%CHECK_SPACE Check the space, operators, crossover and mutation settings of an algorithm.
if nargin < 2
    problem = [];
end
space = string(alg.space);
ypea.internal.check(isscalar(space) && any(space == ["encoded", "native"]), ...
    "space must be ""encoded"" or ""native""");
ypea.internal.check(isempty(alg.operators) || isstruct(alg.operators), ...
    "operators must be a struct with one field per variable name, or empty");
ypea.internal.check(isempty(alg.operators) || space == "native", "operators need space=""native""");
ypea.operators.check_operator(alg.crossover, "crossover", space, problem);
ypea.operators.check_operator(alg.mutation, "mutation", space, problem);
end
