function f = schwefel_2_26(x)
%SCHWEFEL_2_26 sum (c - x_i sin(sqrt|x_i|)) with c = 418.9829..., so the minimum is 0.
%   Yao et al. (1999) f8, shifted up by c per coordinate. Inside [-500, 500]
%   it is the standard function. Outside, it uses the boundary treatment of
%   the modified Schwefel function in the CEC 2017 technical report, so the
%   minimum stays 0 when the function is shifted or rotated.
xs = ypea.benchmarks.schwefel_x();
c = xs * sin(sqrt(xs));
d = size(x, 2);
a = abs(x);
m = 500 - mod(a, 500);  % reflection of the part beyond the box
out = a > 500;
y = x;
y(out) = sign(x(out)) .* m(out);
g = y .* sin(sqrt(abs(y)));
g(out) = g(out) - (a(out) - 500).^2 / (10000 * d);
f = sum(c - g, 2);
end
