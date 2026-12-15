function out = holm(p)
%HOLM Holm adjusted p values of a family of tests, in the order of p.
%   out = ypea.experiment.stats.holm(p) with
%   APV_i = min(1, max over j <= i of (m - j + 1) p_j) for the m sorted p values.
%   out is a row.
p = double(p(:)');
m = numel(p);
out = zeros(1, m);
[~, order] = sort(p);  % stable, as Python's sorted
running = 0;
for j = 1:m
    i = order(j);
    running = max(running, (m - j + 1) * p(i));
    out(i) = min(1, running);
end
end
