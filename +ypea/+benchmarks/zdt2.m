function f = zdt2(x)
%ZDT2 Concave front f2 = 1 - f1^2. x in [0, 1]^d, d = 30.
%   x has one point per row (n x d). f is n x 2. Zitzler, Deb and Thiele (2000).
f1 = x(:, 1);
g = 1 + 9 * mean(x(:, 2:end), 2);
f = [f1, g .* (1 - (f1 ./ g) .^ 2)];
end
