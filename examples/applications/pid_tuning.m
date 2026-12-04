% PID controller tuning: the best gains for a step change of the set point.
%
% A PID controller drives a plant (here three equal first order lags, 1 / (s + 1)^3) to a set
% point. Its control signal is u = Kp e + Ki (integral of e) - Kd dy/dt, where e is the error
% between the set point and the output. The goal is the smallest ITAE (integral of time times
% absolute error) after a unit step of the set point, with at most 5 percent overshoot and a
% control signal within +-10 (the actuator's range).
%
% The classic Ziegler and Nichols rule gives Kp = 4.8, Ki = 2.65 and Kd = 2.18 for this plant,
% with an ITAE of 5.54 and 54 percent overshoot.
%
%     pid_tuning                   % tune with L-SHADE
%     out = "plots"; pid_tuning    % also save a plot in the folder plots

if ~exist("out", "var")
    out = "";
end

plant = struct();
plant.dt = 0.01;  % simulation time step (s)
plant.times = 0:plant.dt:20;

% the plant 1 / (s + 1)^3 as x' = A x + B u, with output y = x3
plant.A = [
    -1.0 0.0 0.0
    1.0 -1.0 0.0
    0.0 1.0 -1.0
    ];
plant.B = [1.0 0.0 0.0];

plant.max_overshoot = 0.05;
plant.max_control = 10.0;

% Ziegler and Nichols: ultimate gain 8 and period 2 pi / sqrt(3) for this plant
ultimate_period = 2 * pi / sqrt(3);
ziegler_nichols = [4.8, 4.8 / (ultimate_period / 2), 4.8 * ultimate_period / 8];

problem = ypea.Problem( ...
    vars=ypea.Real("gains", shape=3, lb=0, ub=20), ...
    objective=@(sol) tuning_objective(sol.gains, plant), ...
    outputs=2, ...
    vectorized=true, ...
    name="PID");
result = ypea.LSHADE(max_nfe=3000).solve(problem, seed=1);
disp(result.summary())
fprintf("gains Kp, Ki, Kd: %s\n", mat2str(round(result.best.solution.gains, 3)))
if out ~= ""
    if ~isfolder(out)
        mkdir(out);
    end
    fig = plot_responses(result, ziegler_nichols, plant);
    exportgraphics(fig, fullfile(out, "pid.png"));
end

function [outputs, controls] = simulate(kp, ki, kd, plant)
% Step responses of a batch of PID controllers, one row per controller.
%
% Returns the outputs y and the control signals u, one row per controller and one column per time.
n = numel(kp);
times = plant.times;
x = zeros(n, 3);  % plant states
integral = zeros(n, 1);
outputs = zeros(n, numel(times));
controls = zeros(n, numel(times));
for k = 1:numel(times)
    y = x(:, 3);
    err = 1.0 - y;  % the set point is 1
    slope = x(:, 2) - x(:, 3);  % dy/dt of this plant
    u = kp .* err + ki .* integral - kd .* slope;  % derivative on the output, no kick at the step
    outputs(:, k) = y;
    controls(:, k) = u;
    integral = integral + err * plant.dt;
    x = x + plant.dt * (x * plant.A' + u * plant.B);
end
end

function [itae, limits] = tuning_objective(gains, plant)
kp = gains(:, 1);
ki = gains(:, 2);
kd = gains(:, 3);
% unstable gains may overflow: their value is then infinite or NaN
[y, u] = simulate(kp, ki, kd, plant);
itae = sum(plant.times .* abs(1.0 - y), 2) * plant.dt;
overshoot = max(y, [], 2) - 1.0;
largest_control = max(abs(u), [], 2);
limits = [
    overshoot - plant.max_overshoot, ...
    largest_control - plant.max_control
    ];
end

function fig = plot_responses(result, ziegler_nichols, plant)
% Step responses and control signals of the tuned and the Ziegler and Nichols controllers.
gains = [result.best.solution.gains; ziegler_nichols];
[y, u] = simulate(gains(:, 1), gains(:, 2), gains(:, 3), plant);
times = plant.times;
labels = ["tuned", "Ziegler and Nichols"];
styles = ["-", "--"];

fig = figure(Position=[100 100 700 500]);
layout = tiledlayout(fig, 2, 1);
top = nexttile(layout);
hold(top, "on")
bottom = nexttile(layout);
hold(bottom, "on")
for i = 1:2
    plot(top, times, y(i, :), styles(i), DisplayName=labels(i));
    plot(bottom, times, u(i, :), styles(i), DisplayName=labels(i));
end

limit = 1.0 + plant.max_overshoot;
yline(top, 1.0, ":", "set point 1", Color=[0.5 0.5 0.5], LabelHorizontalAlignment="right", ...
    LabelVerticalAlignment="bottom", HandleVisibility="off");
yline(top, limit, ":", sprintf("overshoot limit %g", limit), Color="red", LabelHorizontalAlignment="right", ...
    HandleVisibility="off");
[peak_value, peak] = max(y(2, :));
text(top, times(peak) + 0.5, peak_value, sprintf("%.0f%% overshoot", 100 * (peak_value - 1)));

yline(bottom, plant.max_control, ":", sprintf("control limit |u| <= %g", plant.max_control), Color="red", ...
    LabelHorizontalAlignment="right", LabelVerticalAlignment="bottom", HandleVisibility="off");
ylabel(top, "output y")
ylabel(bottom, "control u")
xlabel(bottom, "time (s)")
linkaxes([top bottom], "x")
legend(top)
end
