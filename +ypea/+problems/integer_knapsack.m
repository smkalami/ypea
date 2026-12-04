function p = integer_knapsack(values, weights, capacity, upper, varargin)
%INTEGER_KNAPSACK A bounded knapsack: item i may be packed from 0 to upper(i) times.
%   p = ypea.problems.integer_knapsack(values, weights, capacity, upper, name="integer_knapsack", optimum=[], source="")
%
%   The variable is ypea.Integer("x", shape=n, lb=0, ub=upper). Otherwise as
%   ypea.problems.knapsack.
o = ypea.internal.parse_args(varargin, string.empty, ...
    struct("name", "integer_knapsack", "optimum", [], "source", ""), "ypea.problems.integer_knapsack");
[v, W, c] = ypea.problems.knapsack_data(values, weights, capacity);
n = numel(v);
p = ypea.Problem(vars=ypea.Integer("x", shape=n, lb=0, ub=upper), ...
    objective=ypea.problems.knapsack_objective(v, W, c), sense="max", vectorized=true, ...
    name=o.name, optimum=o.optimum, info=struct("source", string(o.source), "best_known", o.optimum));
end
