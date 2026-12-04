function F = pareto_front(name, n_points, m)
%PARETO_FRONT Points on the true Pareto front of a benchmark, one per row (n x m).
%   F = ypea.benchmarks.pareto_front(name, n_points, m), n_points default 1000,
%   m default 2 for ZDT and 3 for DTLZ and WFG.
%
%   DTLZ1 to DTLZ4 and WFG4 to WFG9 use the Das and Dennis lattice (the
%   largest with at most n_points points), projected on the front. ZDT and
%   the degenerate fronts (DTLZ5, DTLZ6, WFG3) have exactly n_points points,
%   evenly spaced in the first parameter. ZDT5 has its 31 discrete points.
%   DTLZ7 uses a grid in the front objectives with at most n_points points.
%   WFG1 and WFG2 take, for each Das and Dennis direction, the point of a
%   dense sample of the front closest to it, so they have at most n_points
%   points (fewer on the disconnected WFG2 front, where several directions
%   share a point at the edge of a gap). When two candidates are exactly as
%   close to a direction, rounding decides, so a few WFG1 and WFG2 points for
%   3 or more objectives can differ from Python's (equally close) choice.
if nargin < 2 || isempty(n_points)
    n_points = 1000;
end
if nargin < 3
    m = [];
end
key = lower(string(name));
reg = ypea.benchmarks.multi_registry();
b = reg([reg.name] == key);
if isempty(b)
    error("ypea:benchmark", "Unknown benchmark ""%s"". Known: %s.", name, strjoin([reg.name], ", "));
end
if ~isempty(b.n_obj) && ~isempty(m) && m ~= b.n_obj
    error("ypea:benchmark", "%s has %d objectives.", name, b.n_obj);
end
if ~isempty(b.n_obj)
    m = b.n_obj;
elseif isempty(m)
    m = b.default_m;
end
if m < 2 || n_points < 2
    error("ypea:benchmark", "pareto_front needs m >= 2 and n_points >= 2.");
end
switch b.suite
    case "ZDT"
        F = front_zdt(key, n_points);
    case "DTLZ"
        F = front_dtlz(key, n_points, m);
    otherwise
        F = front_wfg(key, n_points, m);
end
end

function F = front_zdt(name, n)
if name == "zdt5"
    f1 = (1:31)';
    F = [f1, 10 ./ f1];
    return
end
if name == "zdt3"
    f1 = linspace(0, 1, 100 * n + 1)';
    f2 = 1 - sqrt(f1) - f1 .* sin(10 * pi * f1);
    keep = first_records(f2, false);
    F = even([f1(keep), f2(keep)], n);
    return
end
start = 0;
if name == "zdt6"
    x1 = atan(9 * pi) / (6 * pi);  % f1 is smallest here: tan(6 pi x) = 9 pi
    start = 1 - exp(-4 * x1) * sin(6 * pi * x1) ^ 6;  % 0.2807753...
end
f1 = linspace(start, 1, n)';
if any(name == ["zdt2", "zdt6"])
    f2 = 1 - f1 .^ 2;
else
    f2 = 1 - sqrt(f1);
end
F = [f1, f2];
end

function F = front_dtlz(name, n, m)
switch name
    case "dtlz1"
        F = ypea.benchmarks.das_dennis(n, m) / 2;
    case {"dtlz2", "dtlz3", "dtlz4"}
        w = ypea.benchmarks.das_dennis(n, m);
        F = w ./ sqrt(sum(w .^ 2, 2));
    case {"dtlz5", "dtlz6"}
        theta = repmat(pi / 4, n, m - 1);
        theta(:, 1) = linspace(0, pi / 2, n)';
        F = ypea.internal.MultiParts.cos_sin(theta);
    otherwise  % dtlz7: separable, so the front is the product of the 1D nondominated parts
        f = linspace(0, 1, 20001)';
        f = f(first_records(ypea.internal.MultiParts.dtlz7_t(f), true));
        q = max(2, floor(n ^ (1 / (m - 1)) + 1e-9));
        f = even(f, q);
        grid = grid_rows(repmat({f}, 1, m - 1));
        F = [grid, 2 * (m - sum(ypea.internal.MultiParts.dtlz7_t(grid), 2))];
end
end

function F = front_wfg(name, n, m)
s = 2 * (1:m);
if any(name == ["wfg1", "wfg2"])
    % The whole WFG1 surface is nondominated. On WFG2 a point is nondominated exactly when
    % its first parameter is nondominated for two objectives (h_M depends on it alone, and
    % it scales the other objectives by one common factor). Dense candidates on the
    % surface, then the one closest to each reference direction for an even spread.
    if name == "wfg1"
        shape = @ypea.internal.MultiParts.convex_mixed;
    else
        shape = @ypea.internal.MultiParts.convex_disc;
    end
    if m == 2
        F = even_arc(s .* shape(linspace(0, 1, 100 * n)'), n);
        return
    end
    q = max(2, ypea.internal.round_even((10 * n) ^ (1 / (m - 1))));
    p1 = linspace(0, 1, q)';
    if name == "wfg2"
        p1 = p1(ypea.benchmarks.nondominated(ypea.internal.MultiParts.convex_disc(p1)));
    end
    p = grid_rows([{p1}, repmat({linspace(0, 1, q)'}, 1, m - 2)]);
    F = closest_to_directions(s .* shape(p), n, s);
    return
end
if name == "wfg3"
    p = 0.5 * ones(n, m - 1);
    p(:, 1) = linspace(0, 1, n)';
    F = s .* ypea.internal.MultiParts.linear(p);
    return
end
w = ypea.benchmarks.das_dennis(n, m);
F = s .* w ./ sqrt(sum(w .^ 2, 2));
end

function g = grid_rows(axes)
% every combination of the axis values, one per row, the last axis changing fastest
k = numel(axes);
out = cell(1, k);
[out{k:-1:1}] = ndgrid(axes{k:-1:1});
g = zeros(numel(out{1}), k);
for j = 1:k
    g(:, j) = out{j}(:);
end
end

function tf = first_records(values, larger)
% entries strictly better than all earlier ones (a 1D nondominated sweep)
if larger
    best = cummax(values, 1);
    tf = values > [-Inf; best(1:end - 1)];
else
    best = cummin(values, 1);
    tf = values < [Inf; best(1:end - 1)];
end
end

function F = even(F, n)
% n rows of F spread evenly by index (F has more rows)
if size(F, 1) <= n
    return
end
F = F(ypea.internal.round_even(linspace(0, size(F, 1) - 1, n)) + 1, :);
end

function F = even_arc(F, n)
% about n points of a dense 2D curve sample F, evenly spaced in arc length; dominated points
% are removed first, and the jumps across the gaps they leave count as zero length
keep = ypea.benchmarks.nondominated(F);
steps = sqrt(sum(diff(F, 1, 1) .^ 2, 2));
ds = steps(keep(2:end) & keep(1:end - 1));
idx = find(keep);
seg = zeros(numel(idx) - 1, 1);
seg(diff(idx) == 1) = ds;
c = [0; cumsum(seg)];
v = linspace(0, c(end), n)';
% numpy's searchsorted (left): how many entries of c are smaller than each v
[~, order] = sortrows([[v; c], [zeros(n, 1); ones(numel(c), 1)]], [1 2]);
is_c = order > n;
smaller = cumsum(is_c);
pick = zeros(n, 1);
pick(order(~is_c)) = smaller(~is_c);
pick = min(max(pick, 0), numel(idx) - 1);
F = F(idx(unique(pick) + 1), :);
end

function F = closest_to_directions(F, n, scale)
% for each Das and Dennis direction, the row of F (divided by scale) closest to its ray
G = F ./ scale;
w = ypea.benchmarks.das_dennis(n, size(F, 2));
w = w ./ sqrt(sum(w .^ 2, 2));
sq = sum(G .^ 2, 2);
% squared distance from a point to the ray along w: |g|^2 - (g . w)^2
d = sq' - (w * G') .^ 2;
[~, pick] = min(d, [], 2);
F = unique(F(unique(pick), :), "rows");
end
