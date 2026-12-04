function p = knapsack(values, weights, capacity, varargin)
%KNAPSACK A 0/1 knapsack problem, or a multidimensional one when weights is a matrix.
%   p = ypea.problems.knapsack(values, weights, capacity, name="knapsack", optimum=[], source="")
%
%   values    1 x n values of the items.
%   weights   1 x n weights, or m x n for m constraints.
%   capacity  A number, or m capacities.
%
%   The problem maximizes the total value x * values' subject to
%   weights * x' <= capacity. The variable is ypea.Binary("x", shape=n), and
%   the objective returns [f, g] with g = weights * x' - capacity. The
%   problem is vectorized.
o = ypea.internal.parse_args(varargin, string.empty, ...
    struct("name", "knapsack", "optimum", [], "source", ""), "ypea.problems.knapsack");
[v, W, c] = ypea.problems.knapsack_data(values, weights, capacity);
p = ypea.Problem(vars=ypea.Binary("x", shape=numel(v)), objective=ypea.problems.knapsack_objective(v, W, c), ...
    sense="max", vectorized=true, name=o.name, optimum=o.optimum, ...
    info=struct("source", string(o.source), "best_known", o.optimum));
end
