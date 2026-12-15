function out = kruskal(samples)
%KRUSKAL Kruskal-Wallis test of two or more samples of runs on one problem.
%   out = ypea.experiment.stats.kruskal(samples) with samples a cell array
%   holding one vector of run values each. out.h is the statistic with the
%   tie correction (as in SciPy's kruskal), and out.p its chi-squared p value
%   with one degree of freedom less than the number of samples. When all
%   values are equal the test is undefined, and the result is h = 0 and
%   p = 1. Infinite values tie with each other.
if ~iscell(samples) || numel(samples) < 2 || any(cellfun(@isempty, samples))
    error("ypea:settings", "kruskal needs two or more samples, each with at least one value");
end
allv = [];
for k = 1:numel(samples)
    allv = [allv; double(samples{k}(:))]; %#ok<AGROW>
end
n = numel(allv);
[~, ~, inv] = unique(allv);
t = accumarray(inv, 1);  % size of each group of equal values
c = 0;
if n > 1
    c = 1 - (sum(t .^ 3) - n) / (n ^ 3 - n);
end
if c <= 0
    out = struct("h", 0, "p", 1);
    return
end
r = ypea.experiment.stats.rankdata(allv);
h = 0;
start = 0;
for k = 1:numel(samples)
    len = numel(samples{k});
    h = h + sum(r(start + 1:start + len)) ^ 2 / len;
    start = start + len;
end
h = (12 / (n * (n + 1)) * h - 3 * (n + 1)) / c;
p = gammainc(h / 2, (numel(samples) - 1) / 2, "upper");  % chi-squared survival function
out = struct("h", h, "p", p);
end
