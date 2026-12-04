function f = wfg4(x, m, k)
%WFG4 Concave front, multimodal shift on all variables.
%   f = ypea.benchmarks.wfg4(x, m, k), m objectives (default 3), k position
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
f = ypea.internal.MultiParts.concave_wfg(ypea.internal.MultiParts.s_multi(y, 30, 10, 0.35), m, k);
end
