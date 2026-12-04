function [mark, p] = rank_sum(a, b, alpha, smaller_is_better)
%RANK_SUM Wilcoxon rank sum test (the Mann Whitney U test) of sample a against sample b.
%   [mark, p] = ypea.experiment.stats.rank_sum(a, b, alpha=0.05, smaller_is_better=true)
%   mark is "+" when a is significantly better than b, "-" when it is
%   significantly worse, and "=" otherwise. p is the two-sided p value.
%
%   The p value is computed as SciPy's mannwhitneyu does by default: the exact
%   distribution of U when neither sample is larger than 8 and there are no
%   ties, and otherwise the normal approximation with the tie and continuity
%   corrections. When all values are equal the test is undefined, and the
%   result is "=" with p = 1.
if nargin < 3 || isempty(alpha)
    alpha = 0.05;
end
if nargin < 4 || isempty(smaller_is_better)
    smaller_is_better = true;
end
a = double(a(:));
b = double(b(:));
both = [a; b];
if max(both) == min(both)
    mark = "=";
    p = 1;
    return
end
n1 = numel(a);
n2 = numel(b);
ranks = ypea.experiment.stats.rankdata(both);
u1 = sum(ranks(1:n1)) - n1 * (n1 + 1) / 2;
u2 = n1 * n2 - u1;
[~, ~, inv] = unique(both);
t = accumarray(inv, 1);  % size of each group of equal values
if (n1 > 8 && n2 > 8) || any(t > 1)
    % normal approximation, with the tie correction and the continuity correction
    n = n1 + n2;
    s = sqrt(n1 * n2 / 12 * ((n + 1) - sum(t .^ 3 - t) / (n * (n - 1))));
    d = u1 - n1 * n2 / 2;
    z = (d - 0.5 * sign(d)) / s;
    p = erfc(abs(z) / sqrt(2));  % 2 * P(Z > |z|)
else
    p = 2 * exact_cdf(n1 * n2 - max(u1, u2), n1, n2);
end
p = min(max(p, 0), 1);
if ~(p < alpha)
    mark = "=";
elseif (u1 < n1 * n2 / 2) == logical(smaller_is_better)  % a tends to have the smaller values
    mark = "+";
else
    mark = "-";
end
end

function c = exact_cdf(k, n1, n2)
% P(U <= k) under the null hypothesis, for k <= n1 * n2 / 2. The counts of each U come
% from the recurrence that SciPy uses (Andreas Loeffler's method).
m = min(n1, n2);
big = max(n1, n2);
s = zeros(k + 1, 1);  % s(u + 1) = sigma(u)
for d = 1:m
    s(d + 1:d:k + 1) = s(d + 1:d:k + 1) + d;
end
for d = big + 1:big + m
    s(d + 1:d:k + 1) = s(d + 1:d:k + 1) - d;
end
f = zeros(k + 1, 1);  % f(u + 1) = number of arrangements with U = u
f(1) = 1;
for u = 1:k
    f(u + 1) = sum(f(1:u) .* s(u + 1:-1:2)) / u;
end
c = sum(f) / nchoosek_exact(n1 + n2, m);
end

function c = nchoosek_exact(n, k)
% binomial coefficient as a double, without nchoosek's warning for large values
c = exp(gammaln(n + 1) - gammaln(k + 1) - gammaln(n - k + 1));
c = round(c);
end
