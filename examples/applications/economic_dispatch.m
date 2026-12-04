% Economic dispatch: share the demand among generators at the lowest fuel cost.
%
% Two classic test systems:
%
% - 6 units (Gaing 2003), demand 1263 MW, with transmission losses, ramp rate limits and
%   prohibited operating zones. Best known cost 15449.90 $/h.
% - 13 units with valve-point effects (Sinha, Chakrabarti and Chattopadhyay 2003), demand 1800 MW,
%   no losses. The valve points make the cost curve wavy, with many local minima. Best known cost
%   17963.83 $/h.
%
% Data: Z.-L. Gaing, IEEE Trans. Power Systems 18(3), 2003, 1187 to 1195, with the loss constant
% B00 = 0.0056 of the author's 2004 closure. N. Sinha, R. Chakrabarti and P. K. Chattopadhyay, IEEE
% Trans. Evolutionary Computation 7(1), 2003, 83 to 93. The 6-unit data were checked against Gaing's
% paper, and the 13-unit data as reprinted in open sources, both against published solutions.
%
%     economic_dispatch                   % solve both systems
%     out = "plots"; economic_dispatch    % also save a plot in the folder plots

if ~exist("out", "var")
    out = "";
end

% ---------------------------------------------------------------- 6 units with losses

six = struct();
six.demand = 1263;  % MW

% cost of unit i: a(i) + b(i) P + c(i) P^2 in $/h, with P in MW
six.a = [240 200 220 200 220 190];
six.b = [7.0 10.0 8.5 11.0 10.5 12.0];
six.c = [0.0070 0.0095 0.0090 0.0090 0.0080 0.0075];

six.p_min = [100 50 80 50 50 50];
six.p_max = [500 200 300 150 200 120];
six.p_previous = [440 170 200 150 190 110];  % output in the previous hour
six.ramp_up = [80 50 65 50 50 50];  % MW per hour
six.ramp_down = [120 90 100 90 90 90];

% prohibited operating zones: two ranges per unit where it must not run
six.zones = {
    [210 240; 350 380]
    [90 110; 140 160]
    [150 170; 210 240]
    [80 90; 110 120]
    [90 110; 140 150]
    [75 85; 100 105]
    };

% transmission loss coefficients (Kron's formula), per unit on a 100 MVA base
six.loss_b = [
    0.0017 0.0012 0.0007 -0.0001 -0.0005 -0.0002
    0.0012 0.0014 0.0009 0.0001 -0.0006 -0.0001
    0.0007 0.0009 0.0031 0.0000 -0.0010 -0.0006
    -0.0001 0.0001 0.0000 0.0024 -0.0006 -0.0008
    -0.0005 -0.0006 -0.0010 -0.0006 0.0129 -0.0002
    -0.0002 -0.0001 -0.0006 -0.0008 -0.0002 0.0150
    ];
six.loss_b0 = 1e-3 * [-0.3908 -0.1297 0.7047 0.0591 0.2161 -0.6635];
six.loss_b00 = 0.0056;

% the ramp rates narrow the limits for this hour
six.lower = max(six.p_min, six.p_previous - six.ramp_down);
six.upper = min(six.p_max, six.p_previous + six.ramp_up);

% ---------------------------------------------------------------- 13 units with valve points

thirteen = struct();
thirteen.demand = 1800;  % MW

% cost of unit i: a + b P + c P^2 + |e sin(f (P_min - P))| in $/h
thirteen.a = [550 309 307 240 240 240 240 240 240 126 126 126 126];
thirteen.b = [8.10 8.10 8.10 7.74 7.74 7.74 7.74 7.74 7.74 8.60 8.60 8.60 8.60];
thirteen.c = [0.00028 0.00056 0.00056 0.00324 0.00324 0.00324 0.00324 0.00324 0.00324 ...
    0.00284 0.00284 0.00284 0.00284];
thirteen.e = [300 200 200 150 150 150 150 150 150 100 100 100 100];
thirteen.f = [0.035 0.042 0.042 0.063 0.063 0.063 0.063 0.063 0.063 0.084 0.084 0.084 0.084];
thirteen.p_min = [0 0 0 60 60 60 60 60 60 40 40 55 55];
thirteen.p_max = [680 360 360 180 180 180 180 180 180 120 120 120 120];

% ---------------------------------------------------------------- solve both

problem_6 = ypea.Problem( ...
    vars=ypea.Real("power", lb=six.lower, ub=six.upper), ...
    objective=@(sol) dispatch_6(sol.power, six), ...
    outputs=3, ...
    name="6 units", ...
    optimum=15449.90);
result_6 = ypea.LSHADE(max_nfe=30000).solve(problem_6, seed=1);
disp(result_6.summary())
fprintf("output (MW): %s\n", mat2str(round(result_6.best.solution.power, 2)))
fprintf("losses (MW): %.4f\n", losses(result_6.best.solution.power, six))
fprintf("\n")

problem_13 = ypea.Problem( ...
    vars=ypea.Real("power", lb=thirteen.p_min(1:12), ub=thirteen.p_max(1:12)), ...
    objective=@(sol) dispatch_13(sol.power, thirteen), ...
    outputs=2, ...
    name="13 units", ...
    optimum=17963.83);
result_13 = ypea.DE(max_nfe=100000).solve(problem_13, seed=1);
disp(result_13.summary())

if out ~= ""
    if ~isfolder(out)
        mkdir(out);
    end
    fig = plot_dispatch(result_6, result_13, six, thirteen);
    exportgraphics(fig, fullfile(out, "dispatch.png"));
end

function loss = losses(power, six)
% Transmission losses in MW.
p = power / 100;  % per unit
loss = 100 * (p * six.loss_b * p' + six.loss_b0 * p' + six.loss_b00);
end

function [cost, inside, balance] = dispatch_6(power, six)
cost = sum(six.a + six.b .* power + six.c .* power.^2);

% inequalities (<= 0): how far a unit runs inside a prohibited zone
inside = zeros(1, 12);
for unit = 1:6
    for k = 1:2
        low = six.zones{unit}(k, 1);
        high = six.zones{unit}(k, 2);
        inside(2 * (unit - 1) + k) = min(power(unit) - low, high - power(unit));
    end
end

% equality (= 0): generation covers the demand and the losses
balance = sum(power) - six.demand - losses(power, six);
end

function cost = cost_13(power, thirteen)
valve = abs(thirteen.e .* sin(thirteen.f .* (thirteen.p_min - power)));
cost = sum(thirteen.a + thirteen.b .* power + thirteen.c .* power.^2 + valve);
end

function [cost, out_of_range] = dispatch_13(power, thirteen)
% the optimizer sets units 1 to 12, and unit 13 takes the rest of the demand
last = thirteen.demand - sum(power);
power = [power, last];
out_of_range = max(thirteen.p_min(13) - last, last - thirteen.p_max(13));  % <= 0 when unit 13 is within its limits
cost = cost_13(power, thirteen);
end

function fig = plot_dispatch(result_6, result_13, six, thirteen)
% The output of each unit in the best solutions, against the range it may run in.
power_13 = [result_13.best.solution.power, thirteen.demand - sum(result_13.best.solution.power)];
names = [sprintf("6 units, %s", result_6.algorithm), sprintf("13 units, %s", result_13.algorithm)];
powers = {result_6.best.solution.power, power_13};
lows = {six.lower, thirteen.p_min};
highs = {six.upper, thirteen.p_max};

fig = figure(Position=[100 100 1000 400]);
layout = tiledlayout(fig, 1, 19, TileSpacing="compact");
widths = [6 13];
first = [1 7];
axes_list = cell(1, 2);
for s = 1:2
    ax = nexttile(layout, first(s), [1 widths(s)]);
    axes_list{s} = ax;
    hold(ax, "on")
    power = powers{s};
    units = 1:numel(power);
    gray = [0.83 0.83 0.83];
    for unit = units
        height = highs{s}(unit) - lows{s}(unit);
        rectangle(ax, Position=[unit - 0.2, lows{s}(unit), 0.4, height], FaceColor=gray, EdgeColor="none");
    end
    patch(ax, NaN, NaN, gray, EdgeColor="none", DisplayName="allowed range");  % only for the legend
    plot(ax, units, power, "o", Color=[0.12 0.47 0.71], MarkerFaceColor=[0.12 0.47 0.71], DisplayName="output");
    xticks(ax, units)
    xlabel(ax, "unit")
    title(ax, names(s))
end

% prohibited zones of the 6 units are gaps in their range
for unit = 1:6
    for k = 1:2
        zone = six.zones{unit}(k, :);
        rectangle(axes_list{1}, Position=[unit - 0.25, zone(1), 0.5, zone(2) - zone(1)], ...
            FaceColor="white", EdgeColor="none");
    end
end

% valve points of the 13 units, where the wavy cost curve has a kink
for unit = 1:13
    valve_points = thirteen.p_min(unit):pi / thirteen.f(unit):thirteen.p_max(unit);
    handle = plot(axes_list{2}, unit * ones(size(valve_points)), valve_points, "_", Color="black", ...
        MarkerSize=8, DisplayName="valve point");
    if unit > 1
        handle.HandleVisibility = "off";
    end
end

ylabel(axes_list{1}, "MW")
linkaxes([axes_list{:}], "y")
legend(axes_list{1}, Location="northeast")
legend(axes_list{2}, Location="northeast")
end
