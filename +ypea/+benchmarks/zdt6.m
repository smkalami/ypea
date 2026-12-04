function f = zdt6(x)
%ZDT6 Nonuniform concave front f2 = 1 - f1^2 with f1 >= 0.2808. x in [0, 1]^d, d = 10.
%   x has one point per row (n x d). f is n x 2. Zitzler, Deb and Thiele (2000).
f1 = 1 - exp(-4 * x(:, 1)) .* sin(6 * pi * x(:, 1)) .^ 6;
g = 1 + 9 * mean(x(:, 2:end), 2) .^ 0.25;
f = [f1, g .* (1 - (f1 ./ g) .^ 2)];
end
