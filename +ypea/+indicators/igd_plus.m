function v = igd_plus(points, front)
%IGD_PLUS IGD+: like IGD with the distance counted only where the set is worse than the front.
%   v = ypea.indicators.igd_plus(points, front) uses d+(a, z) = ||max(a - z, 0)||
%   for each front point z against every point a. An empty set of points
%   gives Inf. Ishibuchi, Masuda, Tanigaki and Nojima (2015).
[points, front] = pair(points, front);
if isempty(points)
    v = Inf;
    return
end
out = zeros(size(front, 1), 1);
for i = 1:size(front, 1)
    out(i) = sqrt(min(sum(max(points - front(i, :), 0) .^ 2, 2), [], 1));
end
v = mean(out, 1);
end
