function f = dtlz2(x, m)
%DTLZ2 Spherical front sum f^2 = 1. Default k = 10.
%   f = ypea.benchmarks.dtlz2(x, m), m objectives (default 3), x in [0, 1]^d
%   with d = m - 1 + k, one point per row. f is n x m. Deb, Thiele, Laumanns and Zitzler (2001).
if nargin < 2
    m = 3;
end
[xp, xm] = ypea.internal.MultiParts.dtlz_split(x, m);
f = (1 + ypea.internal.MultiParts.g_sphere(xm)) .* ypea.internal.MultiParts.cos_sin(xp * pi / 2);
end
