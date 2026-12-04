function f = dtlz7(x, m)
%DTLZ7 2^(m - 1) disconnected front regions. Default k = 20.
%   f_i = x_i for i < m, g = 1 + 9 / k sum x_M,
%   f_m = (1 + g) (m - sum f_i / (1 + g) (1 + sin(3 pi f_i))).
%   f = ypea.benchmarks.dtlz7(x, m), m objectives (default 3), x in [0, 1]^d
%   with d = m - 1 + k, one point per row. f is n x m. Deb, Thiele, Laumanns and Zitzler (2001).
if nargin < 2
    m = 3;
end
[xp, xm] = ypea.internal.MultiParts.dtlz_split(x, m);
g = 1 + 9 * mean(xm, 2);
h = m - sum(xp ./ (1 + g) .* (1 + sin(3 * pi * xp)), 2);
f = [xp, (1 + g) .* h];
end
