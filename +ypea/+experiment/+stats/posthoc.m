function out = posthoc(ranks, n, control)
%POSTHOC Each algorithm against a control after a Friedman test (Derrac et al. 2011).
%   out = ypea.experiment.stats.posthoc(ranks, n, control) with the average
%   ranks of k algorithms over n problems and control the index of the
%   control algorithm (from 1). z = (R_i - R_control) / sqrt(k (k + 1) / (6 n))
%   (Derrac et al. 2011, eq. 12), two-sided normal p values, and Holm adjusted
%   p values, APV_i = min(1, max over j <= i of (k - j) p_j) for the sorted p
%   values. out.z, out.p and out.holm are rows with one entry per algorithm and
%   NaN at the control.
ranks = double(ranks(:)');
k = numel(ranks);
se = sqrt(k * (k + 1) / (6 * n));
z = (ranks - ranks(control)) / se;
p = erfc(abs(z) / sqrt(2));
z(control) = NaN;
p(control) = NaN;
holm = nan(1, k);
others = setdiff(1:k, control);
[~, order] = sort(p(others));  % stable, as Python's sorted
running = 0;
for j = 1:numel(order)
    i = others(order(j));
    running = max(running, (k - j) * p(i));
    holm(i) = min(1, running);
end
out = struct("z", z, "p", p, "holm", holm);
end
