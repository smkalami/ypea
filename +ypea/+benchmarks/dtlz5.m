function f = dtlz5(x, m)
%DTLZ5 Degenerate front, a curve on the unit sphere. Default k = 10.
%   f = ypea.benchmarks.dtlz5(x, m), m objectives (default 3), x in [0, 1]^d
%   with d = m - 1 + k, one point per row. f is n x m. The angles theta_i are
%   used directly, not multiplied by pi / 2 again (a typing error of the
%   report). Deb, Thiele, Laumanns and Zitzler (2001).
if nargin < 2
    m = 3;
end
[xp, xm] = ypea.internal.MultiParts.dtlz_split(x, m);
g = ypea.internal.MultiParts.g_sphere(xm);
f = (1 + g) .* ypea.internal.MultiParts.cos_sin(ypea.internal.MultiParts.dtlz5_angles(xp, g));
end
