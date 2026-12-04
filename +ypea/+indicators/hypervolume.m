function v = hypervolume(points, ref, varargin)
%HYPERVOLUME Volume dominated by points and bounded by the reference point ref.
%   v = ypea.indicators.hypervolume(points, ref, n_samples=1e6, seed=0)
%   points is n x m (all objectives minimized) and ref has m values.
%
%   Points that do not strictly dominate ref add nothing and are ignored, and
%   so do dominated and repeated points. The value is exact for 1 to 3
%   objectives (a sort for 2, slices along the third objective for 3, as in
%   the HSO of While, Hingston, Barone and Huband 2006). For 4 and more it is
%   a Monte Carlo estimate from n_samples uniform samples in the box between
%   the best point coordinates and ref, drawn from ypea.Rng(seed), so the
%   same seed gives the same value. MATLAB draws its own random numbers, so
%   the estimate differs from Python's by the sampling error, about
%   V sqrt(q (1 - q) / n_samples) for a box volume V and a dominated share q.
%   Zitzler and Thiele (1998).
o = ypea.internal.parse_args(varargin, ["n_samples", "seed"], struct("n_samples", 1e6, "seed", 0), ...
    "ypea.indicators.hypervolume");
ref = reshape(double(ref), 1, []);
m = numel(ref);
p = as_set(points, "points", m);
p = p(all(p < ref, 2), :);
if isempty(p)
    v = 0;
    return
end
if m == 1
    v = ref - min(p, [], 1);
    return
end
p = unique(p, "rows");
p = p(ypea.benchmarks.nondominated(p), :);
if m == 2
    v = hv2(p, ref);
    return
end
if m == 3
    v = hv3(p, ref);
    return
end
lo = min(p, [], 1);
box = prod(ref - lo);
rng = ypea.Rng(o.seed);
n_samples = double(o.n_samples);
hits = 0;
step = max(1, floor(4e6 / (size(p, 1) * m)));
for s = 0:step:n_samples - 1
    u = lo + rng.random(min(step, n_samples - s), m) .* (ref - lo);
    covered = false(size(u, 1), 1);
    for i = 1:size(p, 1)
        covered = covered | all(p(i, :) <= u, 2);
    end
    hits = hits + nnz(covered);
end
v = box * hits / n_samples;
end

function v = hv2(p, ref)
% exact area for two objectives (p strictly inside the reference point)
p = sortrows(p, [1 2]);
best = cummin(p(:, 2), 1);
prev = [ref(2); best(1:end - 1)];
v = sum((ref(1) - p(:, 1)) .* max(prev - p(:, 2), 0), 1);
end

function v = hv3(p, ref)
% exact volume for three objectives: area of the first i points times the slab depth
% O(n^2 log n), fine for a few thousand points (a dimension sweep would be faster for more)
[~, order] = sort(p(:, 3), 1);
p = p(order, :);
depth = diff([p(:, 3); ref(3)], 1, 1);
v = 0;
for i = 1:size(p, 1)
    if depth(i) > 0
        v = v + hv2(p(1:i, 1:2), ref(1:2)) * depth(i);
    end
end
end
