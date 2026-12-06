function p = speed_reducer()
%SPEED_REDUCER Speed reducer design (Golinski 1973), with the eleven constraints of Mezura-Montes and Coello (2005).
%   p = ypea.problems.speed_reducer()
%
%   Minimize the weight of a gear box. The variables, in ypea.Real("x"), are
%   the face width x1, the tooth module x2, the number of pinion teeth x3
%   (continuous, as in most papers), the shaft lengths x4 and x5 between
%   bearings, and the shaft diameters x6 and x7. The constraints bound the
%   bending and surface stress of the teeth, the deflection and stress of
%   the shafts, and the dimensions. Bounds: 2.6 <= x1 <= 3.6,
%   0.7 <= x2 <= 0.8, 17 <= x3 <= 28, 7.3 <= x4, x5 <= 8.3,
%   2.9 <= x6 <= 3.9, 5.0 <= x7 <= 5.5.
%
%   Best known f = 2994.471066 at (3.5, 0.7, 17, 7.3, 7.715320, 3.350215, 5.286654).
%   Some papers use 7.8 as the lower bound of x5, which makes this point
%   infeasible.
%
%   References: J. Golinski, "An adaptive optimization system applied to
%   machine synthesis", Mechanism and Machine Theory 8 (1973) 419 to 436.
%   E. Mezura-Montes and C. A. C. Coello, "Useful infeasible solutions in
%   engineering optimization with evolutionary algorithms", MICAI 2005,
%   LNAI 3789, 652 to 662.
x_opt = [3.500000000000001, 0.7, 17.0, 7.3, 7.7153199114782485, 3.350214666096448, 5.286654464980222];
info = struct("x_opt", x_opt, "source", "Golinski (1973), Mezura-Montes and Coello (2005)", ...
    "variant", "continuous x3, x5 >= 7.3, eleven constraints");
p = ypea.Problem(vars=ypea.Real("x", lb=[2.6 0.7 17 7.3 7.3 2.9 5.0], ub=[3.6 0.8 28 8.3 8.3 3.9 5.5]), ...
    objective=@objective, vectorized=true, outputs=2, name="speed_reducer", optimum=2994.4710661468202, info=info);
end

function [f, g] = objective(sol)
x = double(sol.x);
x1 = x(:, 1);
x2 = x(:, 2);
x3 = x(:, 3);
x4 = x(:, 4);
x5 = x(:, 5);
x6 = x(:, 6);
x7 = x(:, 7);
f = 0.7854 * x1 .* x2.^2 .* (3.3333 * x3.^2 + 14.9334 * x3 - 43.0934) ...
    - 1.508 * x1 .* (x6.^2 + x7.^2) + 7.4777 * (x6.^3 + x7.^3) + 0.7854 * (x4 .* x6.^2 + x5 .* x7.^2);
g = [27 ./ (x1 .* x2.^2 .* x3) - 1, ...
    397.5 ./ (x1 .* x2.^2 .* x3.^2) - 1, ...
    1.93 * x4.^3 ./ (x2 .* x3 .* x6.^4) - 1, ...
    1.93 * x5.^3 ./ (x2 .* x3 .* x7.^4) - 1, ...
    sqrt((745 * x4 ./ (x2 .* x3)).^2 + 16.9e6) ./ (110 * x6.^3) - 1, ...
    sqrt((745 * x5 ./ (x2 .* x3)).^2 + 157.5e6) ./ (85 * x7.^3) - 1, ...
    x2 .* x3 / 40 - 1, ...
    5 * x2 ./ x1 - 1, ...
    x1 ./ (12 * x2) - 1, ...
    (1.5 * x6 + 1.9) ./ x4 - 1, ...
    (1.1 * x7 + 1.9) ./ x5 - 1];
g(isnan(g)) = Inf;  % 0/0 at a bound counts as violated
end
