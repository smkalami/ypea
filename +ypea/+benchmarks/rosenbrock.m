function f = rosenbrock(x)
%ROSENBROCK sum 100 (x_{i+1} - x_i^2)^2 + (x_i - 1)^2. Jamil and Yang (2013).
%   x has one point per row (n x d). f is n x 1.
a = x(:, 1:end - 1);
b = x(:, 2:end);
f = sum(100 * (b - a.^2).^2 + (a - 1).^2, 2);
end
