function f = wfg8(x, m, k)
%WFG8 Concave front, distance parameters biased by the earlier parameters.
%   f = ypea.benchmarks.wfg8(x, m, k), m objectives (default 3), k position
%   parameters (default 2 (m - 1)), the other variables are distance
%   parameters. x_i in [0, 2 i], one point per row. f is n x m.
%   Huband, Hingston, Barone and While (2006).
if nargin < 2
    m = 3;
end
if nargin < 3
    k = [];
end
[y, k] = ypea.internal.MultiParts.wfg_split(x, m, k);
y(:, k + 1:end) = ypea.internal.MultiParts.s_linear(ypea.internal.MultiParts.b_param(y(:, k + 1:end), ypea.internal.MultiParts.mean_before(y, k)));
f = ypea.internal.MultiParts.concave_wfg(y, m, k);
end
