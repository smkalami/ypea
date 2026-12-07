function d = describe(v, smaller_is_better)
%DESCRIBE Mean, standard deviation, best, worst and median of a sample of runs.
%   d = ypea.experiment.tables.describe(v, smaller_is_better=true) is a struct
%   with mean, std (with n - 1, 0 for a single run), best, worst and median of
%   the runs with a finite value (the feasible runs), plus feasible (their
%   count) and runs (the count of all runs). The statistics are NaN when no run
%   has a finite value. Not Algorithm.describe, which names an algorithm.
if nargin < 2 || isempty(smaller_is_better)
    smaller_is_better = true;
end
all_runs = double(v(:));
v = all_runs(isfinite(all_runs));
if isempty(v)
    d = struct("mean", NaN, "std", NaN, "best", NaN, "worst", NaN, "median", NaN, ...
        "feasible", 0, "runs", numel(all_runs));
    return
end
lo = min(v);
hi = max(v);
s = 0;
if numel(v) > 1
    s = std(v);
end
if smaller_is_better
    best = lo;
    worst = hi;
else
    best = hi;
    worst = lo;
end
d = struct("mean", mean(v), "std", s, "best", best, "worst", worst, "median", median(v), ...
    "feasible", numel(v), "runs", numel(all_runs));
end
