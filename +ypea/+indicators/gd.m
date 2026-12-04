function v = gd(points, front)
%GD Generational distance: the mean distance from each point to the nearest front point.
%   v = ypea.indicators.gd(points, front). points is the approximation set
%   (n x m, for example the front of a run) and front a sample of the true
%   Pareto front (see ypea.benchmarks.pareto_front), all objectives minimized.
%   Distances are Euclidean. An empty set of points gives Inf.
%   This is the mean form (GD_p of Schuetze et al. 2012 with p = 1), as in
%   pymoo. Van Veldhuizen and Lamont (1998) defined sqrt(sum d^2) / n.
[points, front] = pair(points, front);
if isempty(points)
    v = Inf;
else
    v = mean(min_dist(points, front, false), 1);
end
end
