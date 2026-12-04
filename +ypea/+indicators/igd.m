function v = igd(points, front)
%IGD Inverted generational distance: the mean distance from each front point to the set.
%   v = ypea.indicators.igd(points, front), see ypea.indicators.gd. An empty
%   set of points gives Inf. Coello Coello and Reyes Sierra (2004).
[points, front] = pair(points, front);
if isempty(points)
    v = Inf;
else
    v = mean(min_dist(front, points, false), 1);
end
end
