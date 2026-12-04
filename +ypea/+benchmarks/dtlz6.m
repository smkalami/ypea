function f = dtlz6(x, m)
%DTLZ6 DTLZ5 with g = sum x_i^0.1, harder to converge. Default k = 10.
%   f = ypea.benchmarks.dtlz6(x, m), m objectives (default 3), x in [0, 1]^d
%   with d = m - 1 + k, one point per row. f is n x m. Deb, Thiele, Laumanns and Zitzler (2001).
if nargin < 2
    m = 3;
end
[xp, xm] = ypea.internal.MultiParts.dtlz_split(x, m);
g = sum(xm .^ 0.1, 2);
f = (1 + g) .* ypea.internal.MultiParts.cos_sin(ypea.internal.MultiParts.dtlz5_angles(xp, g));
end
