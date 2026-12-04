function d = describe(v, smaller_is_better)
%DESCRIBE Mean, standard deviation, best, worst and median of a sample of runs.
%   d = ypea.experiment.tables.describe(v, smaller_is_better=true) is a struct
%   with mean, std (with n - 1, 0 for a single run), best, worst and median.
%   All are NaN for an empty sample. Not Algorithm.describe, which names an
%   algorithm.
if nargin < 2 || isempty(smaller_is_better)
    smaller_is_better = true;
end
v = double(v(:));
if isempty(v)
    d = struct("mean", NaN, "std", NaN, "best", NaN, "worst", NaN, "median", NaN);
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
d = struct("mean", mean(v), "std", s, "best", best, "worst", worst, "median", median(v));
end
