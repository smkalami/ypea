function f = dtlz4(x, m, alpha)
%DTLZ4 DTLZ2 with the biased mapping x_i^alpha (alpha = 100). Default k = 10.
%   f = ypea.benchmarks.dtlz4(x, m, alpha), m objectives (default 3), x in
%   [0, 1]^d with d = m - 1 + k, one point per row. f is n x m. Deb, Thiele, Laumanns and Zitzler (2001).
if nargin < 2
    m = 3;
end
if nargin < 3
    alpha = 100.0;
end
[xp, xm] = ypea.internal.MultiParts.dtlz_split(x, m);
f = (1 + ypea.internal.MultiParts.g_sphere(xm)) .* ypea.internal.MultiParts.cos_sin(xp .^ alpha * pi / 2);
end
