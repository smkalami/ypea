function p = cvrp(varargin)
%CVRP A capacitated vehicle routing problem from node coordinates or a distance matrix.
%   p = ypea.problems.cvrp(coords, demands, capacity, n_vehicles, distances=[],
%       name="cvrp", optimum=[], source="")
%
%   Node 1 is the depot and nodes 2 to n + 1 are the customers 1 to n. Each
%   of at most k = n_vehicles vehicles leaves the depot, visits some
%   customers and comes back. Every customer is visited once, and the
%   demand served on one route must not exceed the vehicle capacity.
%
%   coords      (n + 1) x 2 node coordinates, the depot first. Without
%               distances, the distances are Euclidean. May be empty when
%               distances is given. Kept in info.coords for plotting.
%   demands     n + 1 demands. The depot's demand (the first value) must be 0.
%   capacity    The vehicle capacity.
%   n_vehicles  The number of vehicles k (the most routes a solution may have).
%   distances   (n + 1) x (n + 1) distance matrix.
%
%   Encoding: one ypea.Permutation("route", n + k - 1). Values 1 to n are
%   the customers, and values above n are separators between routes.
%   Reading the permutation from left to right gives up to k routes in
%   their visiting order, and a route may be empty (fewer vehicles used).
%   The objective is the total distance, with k capacity constraints
%   (load - capacity). Use ypea.problems.cvrp_routes to get the routes of a
%   solution. The data is in p.info. The problem is vectorized.
defaults = struct("coords", [], "demands", [], "capacity", [], "n_vehicles", [], "distances", [], ...
    "name", "cvrp", "optimum", [], "source", "");
o = ypea.internal.parse_args(varargin, ["coords", "demands", "capacity", "n_vehicles"], defaults, "ypea.problems.cvrp");
coords = o.coords;
D = o.distances;
if isempty(coords) && isempty(D)
    error("ypea:problem", "Give coords or distances.");
end
demands = double(o.demands(:)');
if numel(demands) < 2 || demands(1) ~= 0
    error("ypea:problem", "demands must be a vector with the depot first and demand 0 at the depot.");
end
if any(demands < 0)
    error("ypea:problem", "demands must be nonnegative.");
end
nodes = numel(demands);
if ~isempty(coords)
    coords = double(coords);
    if ~isequal(size(coords), [nodes 2])
        error("ypea:problem", "coords must be a %d x 2 matrix.", nodes);
    end
end
if isempty(D)
    D = sqrt((coords(:, 1) - coords(:, 1)').^2 + (coords(:, 2) - coords(:, 2)').^2);
end
D = double(D);
if ~isequal(size(D), [nodes nodes])
    error("ypea:problem", "distances must be a square matrix with one row per node.");
end
k = double(o.n_vehicles);
capacity = double(o.capacity);
if isempty(k) || k < 1 || isempty(capacity) || capacity <= 0
    error("ypea:problem", "n_vehicles must be at least 1 and capacity positive.");
end
n = nodes - 1;
info = struct("coords", coords, "source", string(o.source), "n_customers", n, "n_vehicles", k, ...
    "distances", D, "demands", demands, "capacity", capacity);
p = ypea.Problem(vars=ypea.Permutation("route", n + k - 1), objective=@route_cost, vectorized=true, ...
    outputs=2, name=o.name, optimum=o.optimum, info=info);

    function [f, g] = route_cost(sol)
        % sol.route has one permutation per row
        perm = sol.route;
        rows = size(perm, 1);
        node = perm + 1;  % customer c is node c + 1
        node(perm > n) = 1;  % separators go back to the depot
        tour = [ones(rows, 1), node, ones(rows, 1)];
        f = sum(D(sub2ind([nodes nodes], tour(:, 1:end - 1), tour(:, 2:end))), 2);
        vehicle = 1 + cumsum(perm > n, 2);
        served = demands(node);
        g = zeros(rows, k);
        for v = 1:k
            g(:, v) = sum(served .* (vehicle == v), 2) - capacity;
        end
    end
end
