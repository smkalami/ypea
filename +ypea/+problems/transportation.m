function p = transportation(cost, supply, demand, varargin)
%TRANSPORTATION A transportation problem.
%   p = ypea.problems.transportation(cost, supply, demand, name="transportation", optimum=[], source="")
%
%   Ship goods from m sources with supply(i) to n destinations with
%   demand(j) at unit cost cost(i, j), and minimize the total cost. Each
%   source ships all of its supply, and each destination receives at least
%   its demand. The total supply must be at least the total demand.
%
%   cost    m x n
%   supply  m values
%   demand  n values
%
%   The variable is ypea.FixedSum("x", [m n], target=supply, dim=2): the
%   shipments x(i, j) are nonnegative and each row sums to the supply, so
%   the supply constraints always hold. The demand constraints
%   demand(j) - sum(x(:, j)) <= 0 are the problem's constraints. When the
%   total supply equals the total demand, these hold only with equality,
%   which a metaheuristic reaches only approximately, so give some spare
%   supply for search runs. The data is in p.info. The problem is vectorized.
o = ypea.internal.parse_args(varargin, string.empty, ...
    struct("name", "transportation", "optimum", [], "source", ""), "ypea.problems.transportation");
cost = double(cost);
supply = double(supply(:)');
demand = double(demand(:)');
[m, n] = size(cost);
if ~ismatrix(cost) || numel(supply) ~= m || numel(demand) ~= n
    error("ypea:problem", "cost must be a numel(supply) x numel(demand) matrix.");
end
if any(supply < 0) || any(demand < 0)
    error("ypea:problem", "supply and demand must be nonnegative.");
end
if sum(supply) < sum(demand) * (1 - 1e-12)
    error("ypea:problem", "The total supply is below the total demand, so no solution is feasible.");
end
info = struct("source", string(o.source), "supply", supply, "demand", demand, "cost", cost);
p = ypea.Problem(vars=ypea.FixedSum("x", [m n], target=supply, dim=2), objective=@shipping_cost, ...
    vectorized=true, outputs=2, name=o.name, optimum=o.optimum, info=info);

    function [f, g] = shipping_cost(sol)
        % a batch is k x m x n, and one solution m x n
        x = reshape(double(sol.x), [], m, n);
        k = size(x, 1);
        f = sum(reshape(x .* reshape(cost, [1 m n]), k, []), 2);
        g = demand - reshape(sum(x, 2), k, n);
    end
end
