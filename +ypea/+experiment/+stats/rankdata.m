function r = rankdata(a)
%RANKDATA Ranks from 1 (smallest). Tied values get their average rank.
%   r = ypea.experiment.stats.rankdata(a) has the shape of a.
a = double(a);
[u, ~, inv] = unique(a(:));
counts = accumarray(inv, 1, [numel(u), 1]);
avg = cumsum(counts) - (counts - 1) / 2;
r = reshape(avg(inv), size(a));
end
