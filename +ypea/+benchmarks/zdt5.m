function f = zdt5(x)
%ZDT5 Deceptive binary problem. x holds 0 and 1 bits, d = 30 + 5 j (default 80).
%   u_1 counts the ones in the first 30 bits and u_i the ones in each next
%   group of 5. f1 = 1 + u_1, g = sum v(u_i) with v(u) = 2 + u for u < 5 and
%   v(5) = 1, f2 = g / f1. x has one point per row (n x d). f is n x 2.
%   Zitzler, Deb and Thiele (2000).
[n, d] = size(x);
if d < 35 || mod(d - 30, 5) ~= 0
    error("ypea:benchmark", "zdt5 needs d = 30 + 5 j bits with j >= 1.");
end
u1 = sum(x(:, 1:30), 2);
u = reshape(sum(reshape(x(:, 31:end), n, 5, []), 2), n, []);  % the ones in each group of 5
v = 2 + u;
v(u >= 5) = 1;
f1 = 1 + u1;
f = [f1, sum(v, 2) ./ f1];
end
