function [pi_, dist] = associate(fn, ref)
%ASSOCIATE Association of NSGA-III (Deb and Jain 2014, Algorithm 3).
%   [line, dist] = ypea.nsga.associate(fn, ref): for each normalized point
%   (a row of fn), the reference line (through the origin and a row of ref)
%   at the smallest perpendicular distance, and that distance, as columns.
%   Rows with NaN get line 1 and an infinite distance.
u = ref ./ sqrt(sum(ref .^ 2, 2));
proj = fn * u';
d = zeros(size(fn, 1), size(ref, 1));
for j = 1:size(ref, 1)
    gap = fn - proj(:, j) .* u(j, :);
    d(:, j) = sqrt(sum(gap .^ 2, 2));
end
bad = any(isnan(d), 2);
d(bad, :) = Inf;
[dist, pi_] = min(d, [], 2);
end
