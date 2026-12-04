function p = three_bar_truss()
%THREE_BAR_TRUSS Three bar truss design (Nowacki 1973, Ray and Saini 2001).
%   p = ypea.problems.three_bar_truss()
%
%   Minimize the volume f = (2 sqrt(2) x1 + x2) l of a symmetric truss with
%   bar cross sections x1 (outer bars) and x2 (middle bar), in
%   ypea.Real("x"), subject to three stress constraints, with l = 100 cm,
%   P = 2 kN/cm^2 and sigma = 2 kN/cm^2. Bounds: 0 <= x1, x2 <= 1.
%
%   Best known f = 263.8958434 at (0.7886751, 0.4082483).
%
%   Reference: T. Ray and P. Saini, "Engineering design optimization using a
%   swarm with an intelligent information sharing among individuals",
%   Engineering Optimization 33 (2001) 735 to 748.
x_opt = [0.7886751347347404, 0.40824829006808844];
info = struct("x_opt", x_opt, "source", "Nowacki (1973), Ray and Saini (2001)", ...
    "variant", "three stress constraints");
p = ypea.Problem(vars=ypea.Real("x", shape=2, lb=0, ub=1), objective=@objective, vectorized=true, ...
    outputs=2, name="three_bar_truss", optimum=263.89584337646846, info=info);
end

function [f, g] = objective(sol)
x = double(sol.x);
x1 = x(:, 1);
x2 = x(:, 2);
P = 2;
sigma = 2;
len = 100;
den = sqrt(2) * x1.^2 + 2 * x1 .* x2;
f = (2 * sqrt(2) * x1 + x2) * len;
g = [(sqrt(2) * x1 + x2) ./ den * P - sigma, x2 ./ den * P - sigma, 1 ./ (x1 + sqrt(2) * x2) * P - sigma];
g(isnan(g)) = Inf;  % 0/0 at a bound counts as violated
end
