function p = circle_tsp(varargin)
%CIRCLE_TSP A TSP with n cities evenly spaced on a circle, in shuffled order.
%   p = ypea.problems.circle_tsp(n=30, radius=40, seed=[], center=[50 50])
%
%   The optimal tour follows the circle, so the optimum is the perimeter of
%   the regular polygon, 2 n radius sin(pi / n). MATLAB shuffles with its
%   own generator, so the same seed gives a different city order than the
%   Python version.
defaults = struct("n", 30, "radius", 40, "seed", [], "center", [50 50]);
o = ypea.internal.parse_args(varargin, "n", defaults, "ypea.problems.circle_tsp");
n = o.n;
rng = ypea.Rng(o.seed);
angle = 2 * pi * (rng.permutation(n)' - 1) / n;
coords = [o.center(1) + o.radius * cos(angle), o.center(2) + o.radius * sin(angle)];
p = ypea.problems.tsp(coords, name="circle_tsp" + n, optimum=2 * n * o.radius * sin(pi / n), ...
    source="YPEA toolbox SA example");
end
