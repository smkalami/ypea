function ax = plot_tour(problem, tour, ax)
%PLOT_TOUR Plot a closed tour on the city coordinates of a TSP problem.
%   ax = ypea.problems.plot_tour(problem, tour, ax=gca of a new figure)
%
%   tour is a permutation, a solution struct with a tour field, or a
%   ypea.Result. Returns the axes.
coords = problem.info.coords;
if isempty(coords)
    error("ypea:problem", "This problem has no city coordinates to plot.");
end
if isa(tour, "ypea.Result")
    tour = tour.best.solution;
end
if isstruct(tour)
    tour = tour.tour;
end
if nargin < 3 || isempty(ax)
    ax = axes(figure());
end
closed = [tour, tour(1)];
plot(ax, coords(closed, 1), coords(closed, 2), "-");
hold(ax, "on");
plot(ax, coords(:, 1), coords(:, 2), "o", "Color", "black", "MarkerSize", 4);
hold(ax, "off");
axis(ax, "equal");
title(ax, sprintf("%s: length %g", problem.name, problem.objective(struct("tour", tour))), "Interpreter", "none");
end
