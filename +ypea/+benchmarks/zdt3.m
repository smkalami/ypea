function f = zdt3(x)
%ZDT3 Front of five disconnected parts, f2 = 1 - sqrt(f1) - f1 sin(10 pi f1). d = 30.
%   x has one point per row (n x d). f is n x 2. Zitzler, Deb and Thiele (2000).
f1 = x(:, 1);
g = 1 + 9 * mean(x(:, 2:end), 2);
f = [f1, g .* (1 - sqrt(f1 ./ g) - f1 ./ g .* sin(10 * pi * f1))];
end
