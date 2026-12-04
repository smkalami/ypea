function w = das_dennis(n_points, m)
%DAS_DENNIS Uniform points on the unit simplex (sum 1): the largest lattice with at most n_points.
%   w = ypea.benchmarks.das_dennis(n_points, m) is k x m. The lattice with H
%   divisions has nchoosek(H + m - 1, m - 1) points with coordinates j / H.
%   Das and Dennis (1998), "Normal-boundary intersection", SIAM Journal on
%   Optimization 8(3).
if m < 1 || n_points < 1
    error("ypea:benchmark", "das_dennis needs n_points >= 1 and m >= 1.");
end
if m == 1
    w = 1;
    return
end
h = 1;
while nchoosek(h + m, m - 1) <= n_points
    h = h + 1;
end
% stars and bars: the m - 1 bar positions among h + m - 1 slots
bars = nchoosek(0:h + m - 2, m - 1);
edges = [-ones(size(bars, 1), 1), bars, (h + m - 1) * ones(size(bars, 1), 1)];
w = (diff(edges, 1, 2) - 1) / h;
end
