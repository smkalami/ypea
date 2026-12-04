function v = gd_plus(points, front)
%GD_PLUS GD+: like GD with the distance counted only where a point is worse than the front.
%   v = ypea.indicators.gd_plus(points, front) uses d+(a, z) = ||max(a - z, 0)||,
%   so it is weakly Pareto compliant. An empty set of points gives Inf.
%   Ishibuchi, Masuda, Tanigaki and Nojima (2015), "Modified distance
%   calculation in generational distance and inverted generational distance",
%   EMO 2015.
[points, front] = pair(points, front);
if isempty(points)
    v = Inf;
else
    v = mean(min_dist(points, front, true), 1);
end
end
