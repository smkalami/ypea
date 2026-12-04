function f = wfg1(x, m, k)
%WFG1 Convex and mixed front, flat and polynomial bias. Default l = 20.
%   f = ypea.benchmarks.wfg1(x, m, k), m objectives (default 3), k position
%   parameters (default 2 (m - 1)), the other variables are distance
%   parameters. x_i in [0, 2 i], one point per row. f is n x m.
%   Huband, Hingston, Barone and While (2006).
%   The shift step sets values below 1e-12 to 0, so the optimal distance
%   parameters x_i = 0.7 i reach the front despite rounding.
if nargin < 2
    m = 3;
end
if nargin < 3
    k = [];
end
[y, k] = ypea.internal.MultiParts.wfg_split(x, m, k);
y(:, k + 1:end) = ypea.internal.MultiParts.b_flat(ypea.internal.MultiParts.s_linear(y(:, k + 1:end)));
y = y .^ 0.02;
w = 2 * (1:size(y, 2));
g = k / (m - 1);
t = zeros(size(y, 1), m);
for i = 1:m - 1
    idx = (i - 1) * g + 1:i * g;
    t(:, i) = ypea.internal.MultiParts.r_sum(y(:, idx), w(idx));
end
t(:, m) = ypea.internal.MultiParts.r_sum(y(:, k + 1:end), w(k + 1:end));
f = ypea.internal.MultiParts.wfg_f(t, false, @ypea.internal.MultiParts.convex_mixed);
end
