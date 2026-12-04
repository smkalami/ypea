function p = pressure_vessel(varargin)
%PRESSURE_VESSEL Pressure vessel design (Sandgren 1990, Kannan and Kramer 1994).
%   p = ypea.problems.pressure_vessel(mixed=true)
%
%   Minimize the cost of material, forming and welding of a cylindrical
%   vessel with hemispherical heads. The design is the shell thickness Ts,
%   the head thickness Th, the inner radius R and the length L:
%
%   f = 0.6224 Ts R L + 1.7781 Th R^2 + 3.1661 Ts^2 L + 19.84 Ts^2 R, subject to
%   g1 = -Ts + 0.0193 R, g2 = -Th + 0.00954 R,
%   g3 = -pi R^2 L - 4/3 pi R^3 + 1296000, g4 = L - 240, and 10 <= R, L <= 200.
%
%   mixed=true (the original problem): Ts and Th are integer multiples of
%   0.0625 inch, given by ypea.Integer("thickness", shape=2, lb=1, ub=99) in
%   those units, and ypea.Real("x") holds (R, L). Best known f = 6059.714335
%   at Ts = 0.8125, Th = 0.4375, R = 42.098446, L = 176.636596.
%
%   mixed=false: the continuous version, with ypea.Real("x") = (Ts, Th, R, L)
%   and 0 <= Ts, Th <= 99. Best known f = 5885.332774 at
%   (0.778169, 0.384649, 40.319619, 200), often reported as 5885.3328.
%
%   info holds the best known solution (x_opt), the variant and the source.
%   The problem is vectorized, with constraints g <= 0.
%
%   References: E. Sandgren, "Nonlinear integer and discrete programming in
%   mechanical design optimization", Journal of Mechanical Design 112 (1990)
%   223 to 229. B. K. Kannan and S. N. Kramer, "An augmented Lagrange
%   multiplier based method for mixed integer discrete continuous
%   optimization", Journal of Mechanical Design 116 (1994) 405 to 411.
o = ypea.internal.parse_args(varargin, "mixed", struct("mixed", true), "ypea.problems.pressure_vessel");
source = "Sandgren (1990), Kannan and Kramer (1994)";
if o.mixed
    x_opt = struct("thickness", [13 7], "x", [42.09844559585492, 176.63659584243936]);
    vars = {ypea.Integer("thickness", shape=2, lb=1, ub=99), ypea.Real("x", shape=2, lb=10, ub=200)};
    info = struct("x_opt", x_opt, "source", source, ...
        "variant", "mixed, thicknesses in multiples of 0.0625, four constraints");
    p = ypea.Problem(vars=vars, objective=@mixed_objective, vectorized=true, outputs=2, ...
        name="pressure_vessel", optimum=6059.714335048434, info=info);
else
    x_opt = [0.7781686413751053, 0.3846491626279018, 40.31961872409872, 200.0];
    info = struct("x_opt", x_opt, "source", source, "variant", "continuous, four constraints");
    p = ypea.Problem(vars=ypea.Real("x", lb=[0 0 10 10], ub=[99 99 200 200]), objective=@continuous_objective, ...
        vectorized=true, outputs=2, name="pressure_vessel_continuous", optimum=5885.332773616459, info=info);
end
end

function [f, g] = continuous_objective(sol)
x = double(sol.x);
[f, g] = vessel(x(:, 1), x(:, 2), x(:, 3), x(:, 4));
end

function [f, g] = mixed_objective(sol)
t = 0.0625 * double(sol.thickness);
x = double(sol.x);
[f, g] = vessel(t(:, 1), t(:, 2), x(:, 1), x(:, 2));
end

function [f, g] = vessel(ts, th, r, len)
f = 0.6224 * ts .* r .* len + 1.7781 * th .* r.^2 + 3.1661 * ts.^2 .* len + 19.84 * ts.^2 .* r;
g = [-ts + 0.0193 * r, -th + 0.00954 * r, -pi * r.^2 .* len - 4 / 3 * pi * r.^3 + 1296000, len - 240];
g(isnan(g)) = Inf;  % 0/0 at a bound counts as violated
end
