function reg = multi_registry()
%MULTI_REGISTRY The multi-objective benchmarks: ZDT1 to ZDT6, DTLZ1 to DTLZ7, WFG1 to WFG9.
%   A row of ypea.benchmarks.MultiBenchmark, one per problem, with its bounds,
%   default dimension and number of objectives, and the shape of its front.
%   Sources: Zitzler, Deb and Thiele (2000), "Comparison of multiobjective
%   evolutionary algorithms: Empirical results", Evolutionary Computation 8(2).
%   Deb, Thiele, Laumanns and Zitzler (2001), "Scalable test problems for
%   evolutionary multi-objective optimization", TIK Technical Report 112.
%   Huband, Hingston, Barone and While (2006), "A review of multiobjective test
%   problems and a scalable test problem toolkit", IEEE Transactions on
%   Evolutionary Computation 10(5).
zero = @(d) zeros(1, d);
one = @(d) ones(1, d);
zdt = {
    % name, dimension, front, lower, upper, binary
    "zdt1", 30, "convex", zero, one, false
    "zdt2", 30, "concave", zero, one, false
    "zdt3", 30, "disconnected", zero, one, false
    "zdt4", 10, "convex", @(d) [0, -5 * ones(1, d - 1)], @(d) [1, 5 * ones(1, d - 1)], false
    "zdt5", 80, "discrete", zero, one, true
    "zdt6", 10, "concave", zero, one, false
    };
dtlz = {
    % name, k, front
    "dtlz1", 5, "linear"
    "dtlz2", 10, "concave"
    "dtlz3", 10, "concave"
    "dtlz4", 10, "concave"
    "dtlz5", 10, "degenerate"
    "dtlz6", 10, "degenerate"
    "dtlz7", 20, "disconnected"
    };
wfg = {
    "wfg1", "convex, mixed"
    "wfg2", "convex, disconnected"
    "wfg3", "linear, degenerate"
    "wfg4", "concave"
    "wfg5", "concave"
    "wfg6", "concave"
    "wfg7", "concave"
    "wfg8", "concave"
    "wfg9", "concave"
    };
reg = ypea.benchmarks.MultiBenchmark.empty(1, 0);
for i = 1:size(zdt, 1)
    d = zdt{i, 2};
    reg(end + 1) = ypea.benchmarks.MultiBenchmark(zdt{i, 1}, str2func("ypea.benchmarks." + zdt{i, 1}), ...
        "ZDT", @(m) d, zdt{i, 4}, zdt{i, 5}, zdt{i, 3}, 2, 2, zdt{i, 6}); %#ok<AGROW>
end
for i = 1:size(dtlz, 1)
    k = dtlz{i, 2};
    reg(end + 1) = ypea.benchmarks.MultiBenchmark(dtlz{i, 1}, str2func("ypea.benchmarks." + dtlz{i, 1}), ...
        "DTLZ", @(m) m - 1 + k, zero, one, dtlz{i, 3}, [], 3, false); %#ok<AGROW>
end
for i = 1:size(wfg, 1)
    reg(end + 1) = ypea.benchmarks.MultiBenchmark(wfg{i, 1}, str2func("ypea.benchmarks." + wfg{i, 1}), ...
        "WFG", @(m) 2 * (m - 1) + 20, zero, @(d) 2 * (1:d), wfg{i, 2}, [], 3, false); %#ok<AGROW>
end
end
