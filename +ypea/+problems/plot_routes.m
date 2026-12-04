function ax = plot_routes(problem, solution, ax)
%PLOT_ROUTES Plot the routes of a CVRP solution (needs coordinates).
%   ax = ypea.problems.plot_routes(problem, solution, ax=gca)
%
%   solution is a solution struct with a route field, or the permutation
%   itself. Each route starts and ends at the depot. Returns the axes.
coords = problem.info.coords;
if isempty(coords)
    error("ypea:problem", "The problem has no coordinates to plot.");
end
if nargin < 3 || isempty(ax)
    ax = gca;
end
routes = ypea.problems.cvrp_routes(problem, solution);
hold(ax, "on");
for v = 1:numel(routes)
    r = routes{v};
    if ~isempty(r)
        path = coords([1, r + 1, 1], :);
        plot(ax, path(:, 1), path(:, 2), "-o", "MarkerSize", 4, "DisplayName", sprintf("route %d", v));
    end
end
plot(ax, coords(1, 1), coords(1, 2), "ks", "MarkerSize", 9, "DisplayName", "depot");
hold(ax, "off");
axis(ax, "equal");
end
