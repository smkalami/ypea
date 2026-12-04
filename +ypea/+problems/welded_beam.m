function p = welded_beam()
%WELDED_BEAM Welded beam design, in the seven constraint version of Coello (2000).
%   p = ypea.problems.welded_beam()
%
%   Minimize the fabrication cost f = 1.10471 h^2 l + 0.04811 t b (14 + l)
%   of a beam welded to a support, with weld thickness h, weld length l, bar
%   height t and bar thickness b, all in ypea.Real("x") = (h, l, t, b). The
%   constraints bound the shear stress (tau <= 13600 psi), the bending stress
%   (sigma <= 30000 psi), the end deflection (delta <= 0.25 inch) and the
%   buckling load (P <= Pc), with h <= b, h >= 0.125 and a cost limit of 5.
%   The polar moment of inertia is J = 2 (sqrt(2) h l (l^2 / 12 + ((h + t) / 2)^2))
%   and the buckling load is
%   Pc = 4.013 E sqrt(t^2 b^6 / 36) / L^2 (1 - t / (2 L) sqrt(E / (4 G))),
%   with P = 6000 lb, L = 14 inch, E = 30e6 psi and G = 12e6 psi. Bounds:
%   0.1 <= h, b <= 2 and 0.1 <= l, t <= 10.
%
%   Best known f = 1.724852 at (h, l, t, b) = (0.205730, 3.470489, 9.036624, 0.205730).
%   Other versions of this problem use other constants or constraints, with
%   other best values. info holds x_opt, the variant and the source.
%
%   Reference: C. A. C. Coello, "Use of a self adaptive penalty approach for
%   engineering optimization problems", Computers in Industry 41 (2000) 113 to 127.
x_opt = [0.20572963978607842, 3.4704886656280074, 9.036623910357712, 0.2057296397861004];
info = struct("x_opt", x_opt, "source", "Coello (2000)", "variant", "seven constraints");
p = ypea.Problem(vars=ypea.Real("x", lb=[0.1 0.1 0.1 0.1], ub=[2 10 10 2]), objective=@objective, ...
    vectorized=true, outputs=2, name="welded_beam", optimum=1.7248523085975365, info=info);
end

function [f, g] = objective(sol)
x = double(sol.x);
h = x(:, 1);
len = x(:, 2);
t = x(:, 3);
b = x(:, 4);
P = 6000;
L = 14;
E = 30e6;
G = 12e6;
tau1 = P ./ (sqrt(2) * h .* len);
M = P * (L + len / 2);
R = sqrt(len.^2 / 4 + ((h + t) / 2).^2);
J = 2 * (sqrt(2) * h .* len .* (len.^2 / 12 + ((h + t) / 2).^2));
tau2 = M .* R ./ J;
tau = sqrt(tau1.^2 + 2 * tau1 .* tau2 .* len ./ (2 * R) + tau2.^2);
sigma = 6 * P * L ./ (b .* t.^2);
delta = 4 * P * L^3 ./ (E * t.^3 .* b);
pc = 4.013 * E * sqrt(t.^2 .* b.^6 / 36) / L^2 .* (1 - t / (2 * L) * sqrt(E / (4 * G)));
f = 1.10471 * h.^2 .* len + 0.04811 * t .* b .* (14 + len);
g = [tau - 13600, sigma - 30000, h - b, 0.10471 * h.^2 + 0.04811 * t .* b .* (14 + len) - 5, ...
    0.125 - h, delta - 0.25, P - pc];
g(isnan(g)) = Inf;  % 0/0 at a bound counts as violated
end
