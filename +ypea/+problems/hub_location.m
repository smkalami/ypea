function problem = hub_location(flows, costs, p, alpha, varargin)
%HUB_LOCATION An uncapacitated single allocation p-hub median problem.
%   problem = ypea.problems.hub_location(flows, costs, p, alpha, chi=1, delta=1,
%       name="hub_location", optimum=[], source="")
%
%   Choose p of the n nodes as hubs and allocate every
%   node to one hub (a hub to itself). The flow W(i, j) from node i to node j
%   travels i -> hub(i) -> hub(j) -> j, and its cost per unit is
%   chi C(i, hub(i)) + alpha C(hub(i), hub(j)) + delta C(hub(j), j). The
%   objective is the total cost over all pairs. The discount factor alpha
%   (< 1) models the cheaper transport between hubs.
%
%   flows   n x n flows W.
%   costs   n x n unit transport costs C (usually the distances).
%   p       number of hubs.
%
%   Variables: ypea.Selection("hubs", n, p) gives the hub nodes, and
%   ypea.Integer("alloc", shape=n, lb=1, ub=p) gives each node's hub as an
%   index into hubs. The allocation of a hub node is ignored, since a hub
%   serves itself (see ypea.problems.hub_allocation). The data is in info.
%   The problem is vectorized.
o = ypea.internal.parse_args(varargin, string.empty, ...
    struct("chi", 1, "delta", 1, "name", "hub_location", "optimum", [], "source", ""), "ypea.problems.hub_location");
W = double(flows);
C = double(costs);
n = size(W, 1);
if ~isequal(size(W), [n n]) || ~isequal(size(C), [n n])
    error("ypea:problem", "flows and costs must be square matrices of the same size.");
end
if ~(p >= 1 && p <= n)
    error("ypea:problem", "The number of hubs must be between 1 and n.");
end
chi = double(o.chi);
delta = double(o.delta);
out_flow = sum(W, 2);
in_flow = sum(W, 1)';
info = struct("source", string(o.source), "p", p, "alpha", alpha, "flows", W, "costs", C, ...
    "chi", chi, "delta", delta);
vars = {ypea.Selection("hubs", n, p), ypea.Integer("alloc", shape=n, lb=1, ub=p)};
problem = ypea.Problem(vars=vars, objective=@hub_cost, vectorized=true, outputs=1, name=o.name, ...
    optimum=o.optimum, info=info);

    function f = hub_cost(sol)
        a = ypea.problems.hub_allocation(sol.hubs, sol.alloc);
        f = zeros(size(a, 1), 1);
        for r = 1:size(a, 1)
            h = a(r, :);
            access = C(sub2ind([n n], 1:n, h));  % C(i, hub(i))
            delivery = C(sub2ind([n n], h, 1:n));  % C(hub(j), j)
            between = C(h, h) .* W;
            f(r) = chi * access * out_flow + delta * delivery * in_flow + alpha * sum(between(:));
        end
    end
end
