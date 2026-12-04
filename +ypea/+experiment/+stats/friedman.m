function out = friedman(values, smaller_is_better)
%FRIEDMAN Friedman test. values has one row per problem and one column per algorithm.
%   out = ypea.experiment.stats.friedman(values, smaller_is_better=true) is a
%   struct with ranks (the average rank of each algorithm, 1 is best, a row),
%   n and k (the numbers of problems and algorithms), chi2 and p (Friedman,
%   with the tie correction as in SciPy's friedmanchisquare), and f and p_f
%   (Iman and Davenport). chi2, p, f and p_f are empty with fewer than two
%   problems or algorithms. Missing values (NaN) rank last.
if nargin < 2 || isempty(smaller_is_better)
    smaller_is_better = true;
end
v = double(values);
[n, k] = size(v);
keys = v;
if ~smaller_is_better
    keys = -v;
end
keys(isnan(v)) = Inf;
r = zeros(n, k);
ties = 0;
for i = 1:n
    r(i, :) = ypea.experiment.stats.rankdata(keys(i, :));
    [~, ~, inv] = unique(keys(i, :));
    c = accumarray(inv(:), 1);
    ties = ties + sum(c .^ 3 - c);
end
ranks = mean(r, 1);
out = struct("ranks", ranks, "n", n, "k", k, "chi2", [], "p", [], "f", [], "p_f", []);
if n < 2 || k < 2
    return
end
c = 1 - ties / (n * k * (k * k - 1));
chi2 = 12 * n / (k * (k + 1)) * (sum(ranks .^ 2) - k * (k + 1) ^ 2 / 4);
if c > 0
    chi2 = chi2 / c;
else
    chi2 = 0;
end
out.chi2 = chi2;
denom = n * (k - 1) - chi2;
out.p = gammainc(chi2 / 2, (k - 1) / 2, "upper");  % chi-squared survival function
if denom > 0
    out.f = (n - 1) * chi2 / denom;
    d1 = k - 1;
    d2 = (k - 1) * (n - 1);
    out.p_f = betainc(d2 / (d2 + d1 * out.f), d2 / 2, d1 / 2);  % F survival function
else
    out.f = Inf;
    out.p_f = 0;
end
end
