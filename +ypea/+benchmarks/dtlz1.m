function f = dtlz1(x, m)
%DTLZ1 Linear front sum f = 0.5 with a multimodal g. Default k = 5.
%   f = ypea.benchmarks.dtlz1(x, m), m objectives (default 3), x in [0, 1]^d
%   with d = m - 1 + k, one point per row. f is n x m. Deb, Thiele, Laumanns and Zitzler (2001).
if nargin < 2
    m = 3;
end
[xp, xm] = ypea.internal.MultiParts.dtlz_split(x, m);
g = ypea.internal.MultiParts.g_rastrigin(xm);
f = 0.5 * (1 + g) .* ypea.internal.MultiParts.shape(xp, @(p) p, @(p) 1 - p);
end
