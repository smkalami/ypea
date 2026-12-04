function p = gear_train()
%GEAR_TRAIN Gear train design (Sandgren 1990).
%   p = ypea.problems.gear_train()
%
%   Choose the numbers of teeth (Ta, Tb, Td, Tf) of four gears, integers from
%   12 to 60 in ypea.Integer("teeth"), so that the gear ratio Ta Tb / (Td Tf)
%   is as close as possible to 1/6.931: f = (1/6.931 - Ta Tb / (Td Tf))^2.
%   Only the bounds constrain the problem.
%
%   Best known f = 2.700857e-12 at (16, 19, 43, 49), which is the global
%   optimum (checked by enumeration). Swapping Ta with Tb, or Td with Tf,
%   gives the same value.
%
%   Reference: E. Sandgren, "Nonlinear integer and discrete programming in
%   mechanical design optimization", Journal of Mechanical Design 112 (1990)
%   223 to 229.
info = struct("x_opt", [16 19 43 49], "source", "Sandgren (1990)", ...
    "variant", "integer teeth from 12 to 60, unconstrained");
p = ypea.Problem(vars=ypea.Integer("teeth", shape=4, lb=12, ub=60), objective=@objective, vectorized=true, ...
    outputs=1, name="gear_train", optimum=2.7008571488865134e-12, info=info);
end

function f = objective(sol)
t = double(sol.teeth);
f = (1 / 6.931 - t(:, 1) .* t(:, 2) ./ (t(:, 3) .* t(:, 4))).^2;
end
