function f = levy(x)
%LEVY Levy, with w_i = 1 + (x_i - 1) / 4. CEC 2017 technical report.
%   x has one point per row (n x d). f is n x 1.
w = 1 + (x - 1) / 4;
wi = w(:, 1:end - 1);
wd = w(:, end);
f = sin(pi * w(:, 1)).^2 ...
    + sum((wi - 1).^2 .* (1 + 10 * sin(pi * wi + 1).^2), 2) ...
    + (wd - 1).^2 .* (1 + sin(2 * pi * wd).^2);
end
