function p = gap(cost, resource, capacity, varargin)
%GAP A generalized assignment problem.
%   p = ypea.problems.gap(cost, resource, capacity, sense="min", name="gap", optimum=[], source="")
%
%   Assign each of n jobs to one of m machines. Job j on machine i costs
%   cost(i, j) (or earns it, with sense="max") and uses resource(i, j) of
%   the machine's capacity(i). The total resource used on each machine must
%   not exceed its capacity.
%
%   cost      m x n
%   resource  m x n
%   capacity  m values
%
%   The variable is ypea.Integer("machine", shape=n, lb=1, ub=m): machine(j)
%   is the machine of job j. The objective returns [f, g] with one capacity
%   constraint per machine (resource used - capacity). The data is in
%   p.info (cost, resource, capacity). The problem is vectorized.
o = ypea.internal.parse_args(varargin, string.empty, ...
    struct("sense", "min", "name", "gap", "optimum", [], "source", ""), "ypea.problems.gap");
cost = double(cost);
resource = double(resource);
capacity = double(capacity(:)');
[m, n] = size(cost);
if ~ismatrix(cost) || ~isequal(size(resource), [m n]) || numel(capacity) ~= m
    error("ypea:problem", "cost and resource must be m x n matrices and capacity must have m values.");
end
info = struct("source", string(o.source), "cost", cost, "resource", resource, "capacity", capacity);
p = ypea.Problem(vars=ypea.Integer("machine", shape=n, lb=1, ub=m), objective=@assignment_cost, ...
    sense=o.sense, vectorized=true, outputs=2, name=o.name, optimum=o.optimum, info=info);

    function [f, g] = assignment_cost(sol)
        % sol.machine has one assignment per row
        x = sol.machine;
        jobs = repmat(1:n, size(x, 1), 1);
        idx = sub2ind([m n], x, jobs);
        f = sum(cost(idx), 2);
        used = resource(idx);
        g = zeros(size(x, 1), m);
        for i = 1:m
            g(:, i) = sum(used .* (x == i), 2) - capacity(i);
        end
    end
end
