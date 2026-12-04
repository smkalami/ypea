function f = wfg9(x, m, k)
%WFG9 Concave front, parameter dependent bias, deceptive and multimodal, nonseparable.
%   f = ypea.benchmarks.wfg9(x, m, k), m objectives (default 3), k position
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
y(:, 1:end - 1) = ypea.internal.MultiParts.b_param(y(:, 1:end - 1), ypea.internal.MultiParts.mean_after(y));
y(:, 1:k) = ypea.internal.MultiParts.s_decept(y(:, 1:k));
y(:, k + 1:end) = ypea.internal.MultiParts.s_multi(y(:, k + 1:end), 30, 95, 0.35);
f = ypea.internal.MultiParts.concave_wfg(y, m, k, @ypea.internal.MultiParts.nonsep_groups, @ypea.internal.MultiParts.nonsep_groups);
end
