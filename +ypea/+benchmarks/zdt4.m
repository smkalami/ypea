function f = zdt4(x)
%ZDT4 Rastrigin type g with 21^9 local fronts. x1 in [0, 1], the rest in [-5, 5], d = 10.
%   x has one point per row (n x d). f is n x 2. Zitzler, Deb and Thiele (2000).
f1 = x(:, 1);
y = x(:, 2:end);
g = 1 + 10 * size(y, 2) + sum(y .^ 2 - 10 * cos(4 * pi * y), 2);
f = [f1, g .* (1 - sqrt(f1 ./ g))];
end
