function v = spacing(points)
%SPACING Schott's spacing: the spread of nearest neighbor L1 distances (0 is evenly spaced).
%   v = ypea.indicators.spacing(points) = sqrt(sum (mean(d) - d_i)^2 / (n - 1)),
%   with d_i the smallest L1 distance from point i to another point. Needs at
%   least two points: fewer give NaN. Schott (1995), MSc thesis, MIT.
p = as_set(points, "points");
n = size(p, 1);
if n < 2
    v = NaN;
    return
end
% uses an n by n matrix, fine for fronts of a few thousand points
d = zeros(n, n);
for j = 1:size(p, 2)
    d = d + abs(p(:, j) - p(:, j)');
end
d(1:n + 1:end) = Inf;
d = min(d, [], 2);
v = sqrt(sum((mean(d, 1) - d) .^ 2, 1) / (n - 1));
end
