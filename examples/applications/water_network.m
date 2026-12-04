% Water distribution network design: the cheapest pipe diameters that keep enough pressure.
%
% Water flows by gravity from a reservoir through a looped network of pipes to the demand nodes.
% Each pipe gets one diameter from a catalog. Wider pipes cost more, narrower pipes lose more head
% to friction, and every node must keep a minimum pressure head. The flows in a looped network
% depend on all the diameters at once, so each design is checked by solving the network's
% hydraulic equations.
%
% Two classic instances:
%
% - the two-loop network (Alperovits and Shamir 1977): 8 pipes, 14 diameters, best known cost
%   419 000 $,
% - the Hanoi network (Fujiwara and Khang 1990): 34 pipes, 6 diameters, best known cost about
%   6.081 million $.
%
% Head losses follow the Hazen-Williams formula with the constant 10.667 (SI units, as in EPANET).
% Published costs and feasibility depend on this constant, so results computed with another value
% are not directly comparable.
%
% Data: as reprinted in the benchmark collection of the Centre for Water Systems, University of
% Exeter, and in Zhou, Gao and Simpson (2013, arXiv:1304.7622), checked against each other.
%
%     water_network                   % solve both networks
%     out = "plots"; water_network    % also save a plot in the folder plots

if ~exist("out", "var")
    out = "";
end

% ---------------------------------------------------------------- the two-loop network

two_loop_nodes = [  % node, demand (m3/h), ground elevation (m)
    2 100 150
    3 100 160
    4 120 155
    5 270 150
    6 330 165
    7 200 160
    ];

two_loop_pipes = [  % pipe, from node, to node, length (m)
    1 1 2 1000
    2 2 3 1000
    3 2 4 1000
    4 4 5 1000
    5 4 6 1000
    6 6 7 1000
    7 3 5 1000
    8 5 7 1000
    ];

two_loop_catalog = [  % diameter (inches), cost ($ per m)
    1 2
    2 5
    3 8
    4 11
    6 16
    8 23
    10 32
    12 50
    14 60
    16 90
    18 130
    20 170
    22 300
    24 550
    ];

% ---------------------------------------------------------------- the Hanoi network

hanoi_nodes = [
    2 890 0
    3 850 0
    4 130 0
    5 725 0
    6 1005 0
    7 1350 0
    8 550 0
    9 525 0
    10 525 0
    11 500 0
    12 560 0
    13 940 0
    14 615 0
    15 280 0
    16 310 0
    17 865 0
    18 1345 0
    19 60 0
    20 1275 0
    21 930 0
    22 485 0
    23 1045 0
    24 820 0
    25 170 0
    26 900 0
    27 370 0
    28 290 0
    29 360 0
    30 360 0
    31 105 0
    32 805 0
    ];

hanoi_pipes = [
    1 1 2 100
    2 2 3 1350
    3 3 4 900
    4 4 5 1150
    5 5 6 1450
    6 6 7 450
    7 7 8 850
    8 8 9 850
    9 9 10 800
    10 10 11 950
    11 11 12 1200
    12 12 13 3500
    13 10 14 800
    14 14 15 500
    15 15 16 550
    16 17 16 2730
    17 18 17 1750
    18 19 18 800
    19 3 19 400
    20 3 20 2200
    21 20 21 1500
    22 21 22 500
    23 20 23 2650
    24 23 24 1230
    25 24 25 1300
    26 26 25 850
    27 27 26 300
    28 16 27 750
    29 23 28 1500
    30 28 29 2000
    31 29 30 1600
    32 30 31 150
    33 32 31 860
    34 25 32 950
    ];

hanoi_catalog = [  % cost 1.1 D^1.5 $ per m, with D in inches
    12 45.726
    16 70.400
    20 98.387
    24 129.333
    30 180.748
    40 278.280
    ];

% drawing positions of the nodes (not to scale), the reservoir is node 1
two_loop_layout = [
    1 2 0
    2 1 0
    3 0 0
    4 1 -1
    5 0 -1
    6 1 -2
    7 0 -2
    ];

hanoi_layout = [
    1 5.4 1.4
    2 5.0 1.6
    3 5.0 2.6
    4 5.9 2.6
    5 6.9 2.6
    6 8.1 2.6
    7 8.1 3.2
    8 8.1 4.2
    9 8.1 5.1
    10 7.3 5.1
    11 7.3 5.8
    12 7.3 6.7
    13 5.6 6.7
    14 6.5 5.1
    15 5.7 5.1
    16 5.0 5.1
    17 5.0 4.4
    18 5.0 3.9
    19 5.0 3.2
    20 3.6 2.6
    21 3.6 1.3
    22 3.6 0.9
    23 2.0 2.6
    24 2.0 4.1
    25 2.0 5.1
    26 3.1 5.1
    27 3.9 5.1
    28 0.8 2.6
    29 -0.6 2.6
    30 -0.6 4.4
    31 -0.5 5.1
    32 0.5 5.1
    ];

names = ["two-loop", "hanoi"];
networks = {
    network("two-loop", two_loop_nodes, two_loop_pipes, two_loop_catalog, 210.0, 419000, two_loop_layout)
    network("hanoi", hanoi_nodes, hanoi_pipes, hanoi_catalog, 100.0, 6081119, hanoi_layout)
    };
budgets = [20000 100000];

for i = 1:numel(names)
    net = networks{i};
    problem = ypea.Problem( ...
        vars=ypea.Integer("d", shape=numel(net.length), lb=1, ub=numel(net.diameters)), ...  % catalog positions
        objective=@(sol) network_cost(sol, net), ...
        outputs=2, ...
        vectorized=true, ...
        name=net.name, ...
        optimum=net.best_known, ...
        info=struct("network", net));
    result = ypea.DE(max_nfe=budgets(i)).solve(problem, seed=1);
    gap = 100 * (result.best.obj_value - problem.optimum) / problem.optimum;
    fprintf("%s: cost %s $, best known %s $, gap %.2f%%\n", names(i), with_commas(result.best.obj_value), ...
        with_commas(problem.optimum), gap)
    if out ~= ""
        if ~isfolder(out)
            mkdir(out);
        end
        fig = plot_network(problem, result);
        exportgraphics(fig, fullfile(out, "water-network-" + names(i) + ".png"));
    end
end

function net = network(name, nodes, pipes, catalog, reservoir_head, best_known, layout)
% The data of one instance, in SI units, and the node-pipe incidence matrix.
reservoir = 1;  % node 1 is the reservoir in both networks
inch = 0.0254;  % m
net = struct();
net.name = name;
net.best_known = best_known;
net.reservoir_head = reservoir_head;
net.reservoir = reservoir;
net.min_pressure = 30.0;  % m above ground, at every demand node
net.node_ids = nodes(:, 1)';
net.demand = nodes(:, 2)' / 3600;  % m3/s
net.elevation = nodes(:, 3)';
net.start = pipes(:, 2)';
net.end = pipes(:, 3)';
net.length = pipes(:, 4)';
net.diameters_inch = catalog(:, 1)';
net.diameters = catalog(:, 1)' * inch;  % m
net.unit_cost = catalog(:, 2)';  % $ per m
net.layout = layout;

% incidence: -1 where a pipe starts at a demand node, +1 where it ends
n_pipes = size(pipes, 1);
n_nodes = size(nodes, 1);
net.incidence = zeros(n_pipes, n_nodes);
net.reservoir_term = zeros(1, n_pipes);  % the fixed head at the start or end of each pipe
for k = 1:n_pipes
    ends = [net.start(k), net.end(k)];
    signs = [-1.0, 1.0];
    for e = 1:2
        if ends(e) == reservoir
            net.reservoir_term(k) = signs(e) * reservoir_head;
        else
            net.incidence(k, net.node_ids == ends(e)) = signs(e);
        end
    end
end
end

function heads = solve_hydraulics(net, diameters)
% Heads at the demand nodes for one design (a row of diameters in m).
%
% This is the global gradient algorithm of Todini and Pilati (1988): Newton's method on the
% head loss of every pipe and the flow balance of every node, where each step needs one linear
% solve with the node heads as unknowns.
omega = 10.667;  % Hazen-Williams constant for SI units: Q in m3/s, D and L in m
flow_exponent = 1.852;
diameter_exponent = 4.871;
roughness = 130.0;  % Hazen-Williams C of every pipe
tol = 1e-9;
max_iter = 50;

A = net.incidence;  % (pipes, nodes)
resistance = omega * net.length ./ (roughness^flow_exponent * diameters.^diameter_exponent);
flow = 0.25 * pi * diameters.^2;  % start with a velocity of 1 m/s
heads = net.reservoir_head * ones(1, size(A, 2));
converged = false;
for iteration = 1:max_iter
    abs_flow = max(abs(flow), 1e-8);
    loss = resistance .* abs_flow.^(flow_exponent - 1) .* flow;  % Hazen-Williams head loss
    slope = flow_exponent * resistance .* abs_flow.^(flow_exponent - 1);  % its derivative
    % each pipe: head loss = head at its start - head at its end
    pipe_error = loss + heads * A' + net.reservoir_term;
    % each node: inflow - outflow = demand
    node_error = flow * A - net.demand;

    matrix = A' * diag(1 ./ slope) * A;
    rhs = node_error - (pipe_error ./ slope) * A;
    head_step = (matrix \ rhs')';
    flow_step = -(pipe_error + head_step * A') ./ slope;
    heads = heads + head_step;
    flow = flow + flow_step;
    converged = max(abs(flow_step)) < tol;
    if converged
        break
    end
end
if ~converged
    heads(:) = -Inf;  % never happened in tests, but a design without a solution must not pass
end
end

function p = pressures(choice, net)
% Pressure head (m above ground) at every demand node, for a batch of designs.
p = zeros(size(choice, 1), numel(net.node_ids));
for i = 1:size(choice, 1)
    p(i, :) = solve_hydraulics(net, net.diameters(choice(i, :))) - net.elevation;
end
end

function [cost, deficit] = network_cost(sol, net)
% Cost in $ and pressure deficit of a batch of designs: sol.d holds catalog positions.
cost = sum(net.unit_cost(sol.d) .* net.length, 2);
deficit = net.min_pressure - pressures(sol.d, net);  % <= 0 where the pressure is enough
end

function text_out = with_commas(value)
% A whole number with commas between thousands, like 6,081,119.
digits = sprintf("%.0f", value);
text_out = "";
while strlength(digits) > 3
    text_out = "," + extractAfter(digits, strlength(digits) - 3) + text_out;
    digits = extractBefore(digits, strlength(digits) - 2);
end
text_out = digits + text_out;
end

function fig = plot_network(problem, result)
% The best design: line width by pipe diameter, node color by pressure head, the lowest node ringed.
net = problem.info.network;
choice = result.best.solution.d;
pressure = pressures(choice, net);
position = zeros(max(net.layout(:, 1)), 2);
for row = 1:size(net.layout, 1)
    position(net.layout(row, 1), :) = net.layout(row, 2:3);
end

% Hanoi pipes whose diameter label would touch the label of a joining pipe: [from to side]
label_side = [9 10 1; 3 4 1; 2 3 2];  % 1 below, 2 left

if net.name == "hanoi"
    fig = figure(Position=[100 100 750 550]);
else
    fig = figure(Position=[100 100 550 450]);
end
ax = axes(fig);
hold(ax, "on")
largest = net.diameters_inch(end);
extent = max(net.layout(:, 2:3)) - min(net.layout(:, 2:3));
scale = 0.03 * max(extent);  % label offset in plot units
for k = 1:numel(net.length)
    p1 = position(net.start(k), :);
    p2 = position(net.end(k), :);
    inches = net.diameters_inch(choice(k));
    plot(ax, [p1(1) p2(1)], [p1(2) p2(2)], Color=[0.12 0.47 0.71], LineWidth=1 + 9 * inches / largest);
    % the diameter beside the pipe: above a level pipe, right of a steep one, and below the short
    % pipe from the reservoir (label_side moves three Hanoi labels away from a joining pipe's label)
    middle = (p1 + p2) / 2;
    side = label_side(label_side(:, 1) == net.start(k) & label_side(:, 2) == net.end(k), 3);
    if ismember(net.reservoir, [net.start(k), net.end(k)])
        offset = [-1 -2.5];
        align = "right";
    elseif isequal(side, 1)
        offset = [0 -1];
        align = "center";
    elseif isequal(side, 2)
        offset = [-1 0];
        align = "right";
    elseif abs(p2(1) - p1(1)) > abs(p2(2) - p1(2))
        offset = [0 1];
        align = "center";
    else
        offset = [1 0];
        align = "left";
    end
    label_at = middle + scale * offset;
    text(ax, label_at(1), label_at(2), sprintf('%g"', inches), FontSize=8, HorizontalAlignment=align);
end

reservoir_at = position(net.reservoir, :);
plot(ax, reservoir_at(1), reservoir_at(2), "s", MarkerSize=14, Color=[0.5 0.5 0.5], ...
    MarkerFaceColor=[0.5 0.5 0.5]);
text(ax, reservoir_at(1) + 1.5 * scale, reservoir_at(2), "reservoir");
xs = position(net.node_ids, 1);
ys = position(net.node_ids, 2);
scatter(ax, xs, ys, 60, pressure, "filled", MarkerEdgeColor="black", LineWidth=0.5);
colormap(ax, parula)
caxis(ax, [net.min_pressure, net.min_pressure + 25])
bar_handle = colorbar(ax);
bar_handle.Label.String = sprintf("pressure head (m), at least %g", net.min_pressure);

[lowest_value, lowest] = min(pressure);
scatter(ax, xs(lowest), ys(lowest), 250, "red", LineWidth=1.5);
text(ax, xs(lowest), ys(lowest) - 1.5 * scale, sprintf("lowest %.2f m", lowest_value), ...
    HorizontalAlignment="center", VerticalAlignment="top", Color="red");
title(ax, sprintf("%s: cost %s $", net.name, with_commas(result.best.obj_value)))
axis(ax, "equal", "off")
end
