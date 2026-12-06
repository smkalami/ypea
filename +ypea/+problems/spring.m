function p = spring()
%SPRING Tension/compression spring design (Belegundu 1982, Arora 1989).
%   p = ypea.problems.spring()
%
%   Minimize the weight f = (N + 2) D d^2 of a spring with wire diameter d,
%   mean coil diameter D and N active coils, ypea.Real("x") = (d, D, N),
%   subject to limits on deflection, shear stress, surge frequency and outer
%   diameter (four constraints). Bounds: 0.05 <= d <= 2, 0.25 <= D <= 1.3,
%   2 <= N <= 15. N is continuous, as in most papers.
%
%   Best known f = 0.012665233 at (d, D, N) = (0.051689, 0.356718, 11.288966).
%   The rounded point violates the first constraint by about 4e-6, the
%   stored info.x_opt is feasible.
%
%   Reference: J. S. Arora, Introduction to Optimum Design, McGraw-Hill,
%   1989. A. D. Belegundu, "A study of mathematical programming methods for
%   structural optimization", PhD thesis, University of Iowa, 1982.
x_opt = [0.05168906090950479, 0.35671773563129294, 11.288965995978879];
info = struct("x_opt", x_opt, "source", "Belegundu (1982), Arora (1989)", ...
    "variant", "continuous N, four constraints");
p = ypea.Problem(vars=ypea.Real("x", lb=[0.05 0.25 2], ub=[2 1.3 15]), objective=@objective, ...
    vectorized=true, outputs=2, name="spring", optimum=0.012665232788319424, info=info);
end

function [f, g] = objective(sol)
x = double(sol.x);
d = x(:, 1);
D = x(:, 2);
N = x(:, 3);
f = (N + 2) .* D .* d.^2;
g = [1 - D.^3 .* N ./ (71785 * d.^4), ...
    (4 * D.^2 - d .* D) ./ (12566 * (D .* d.^3 - d.^4)) + 1 ./ (5108 * d.^2) - 1, ...
    1 - 140.45 * d ./ (D.^2 .* N), ...
    (d + D) / 1.5 - 1];
g(isnan(g)) = Inf;  % 0/0 at a bound counts as violated
end
