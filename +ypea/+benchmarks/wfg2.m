function f = wfg2(x, m, k)
%WFG2 Convex and disconnected front, nonseparable distance. l must be even.
%   f = ypea.benchmarks.wfg2(x, m, k), m objectives (default 3), k position
%   parameters (default 2 (m - 1)), the other variables are distance
%   parameters. x_i in [0, 2 i], one point per row. f is n x m.
%   Huband, Hingston, Barone and While (2006).
if nargin < 2
    m = 3;
end
if nargin < 3
    k = [];
end
[y, k] = ypea.internal.MultiParts.wfg_split(x, m, k, true);
y(:, k + 1:end) = ypea.internal.MultiParts.s_linear(y(:, k + 1:end));
t = ypea.internal.MultiParts.reduce(y, m, k, @(q) mean(q, 2), @ypea.internal.MultiParts.mean_pairs);
f = ypea.internal.MultiParts.wfg_f(t, false, @ypea.internal.MultiParts.convex_disc);
end
