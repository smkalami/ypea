% Resource-constrained project scheduling: instance j6021_4 of PSPLIB, 60 activities.
%
% A project has activities with known durations. An activity can start only when all its
% predecessors have ended, and while it runs it needs a number of units of up to four renewable
% resources (workers, machines), each with a fixed capacity per day. The goal is the shortest
% makespan, the time when the last activity ends.
%
% The critical path (precedence only) is 64 days, but the resources stretch the project to an
% optimal makespan of 95. PSPLIB lists 95 as the best known makespan and as a lower bound
% (found by Schutt, Feydy, Stuckey and Wallace), so 95 is optimal. The RCPLIB best known
% solutions of Vanhoucke and Coelho give the same value.
%
% Data: PSPLIB, R. Kolisch and A. Sprecher, "PSPLIB: a project scheduling problem library,"
% European Journal of Operational Research 96, 1996, 205 to 216,
% https://www.om-db.wi.tum.de/psplib/ (file j6021_4.sm of the j60 set).
%
%     project_scheduling                   % solve the instance
%     out = "plots"; project_scheduling    % also save the schedule in the folder plots

if ~exist("out", "var")
    out = "";
end

% PSPLIB j6021_4, one row per activity: number, duration (days), units needed of
% resources 1 to 4, successors. Activities 1 and 62 mark the start and the end.
j6021_4 = [
    "  1   0   0  0  0  0  2 3 4"
    "  2   3   7  0  0  0  5 9 11"
    "  3   5   0  0 10  6  6 29 32"
    "  4   8   8  0  7  0  13 21 33"
    "  5   5   2  0  0  2  12 22"
    "  6   7   0 10 10  0  7 16 17"
    "  7   1   0  0  4  1  8 10 23"
    "  8   8   0  2  0  5  14 36"
    "  9   2   1  0  0  0  48"
    " 10   3   0 10  0  0  60"
    " 11   7   0  2 10  5  33"
    " 12   9   0  0  4  4  14"
    " 13   8   0  7 10  2  15 19"
    " 14  10   9  0  0  0  27 30"
    " 15   1   5  0  5  0  20 23 40"
    " 16   7   0  6  8  0  22 37 46"
    " 17   4   3  4  0  0  18 39 49"
    " 18   3   8 10  1  9  27 31"
    " 19   2   0  0  0  3  27 34"
    " 20   7   5  8  0  4  22 47"
    " 21   6   0  0  0  9  41"
    " 22   8   0  0  0  4  43 45"
    " 23   3   0  0  6  0  24 28 54"
    " 24   7   3  0  0  0  25 26 31"
    " 25   7   0  4  0 10  43 57"
    " 26   7   0  0  3  6  44 45 55"
    " 27   5   5  6  5  0  37 46 53"
    " 28   4  10  0  0  3  39"
    " 29   1   0 10  8  0  38"
    " 30   5   0  4  0  6  35 38 49"
    " 31   2   4  8  4  3  43"
    " 32   6  10  4  2  0  52"
    " 33  10   0  0  7  5  35"
    " 34   3   4 10  0  0  42 59"
    " 35   1   7  0  0  5  53"
    " 36   6   0  6  2  0  37 38 50"
    " 37   2   0  1  3  0  40 54"
    " 38   8   7  0  0 10  54"
    " 39   7  10  0 10  0  48 51"
    " 40   1   8  8  0  5  41 45 47"
    " 41   1   0  1  5  8  42 51 55"
    " 42   2   0  0  0  8  52"
    " 43   4   0  3  0  0  44"
    " 44   7   0  0  2  0  48 53"
    " 45   4   0  0  3  2  51 56"
    " 46   3   5  0 10 10  50 56"
    " 47   3   6 10 10  0  58"
    " 48   7   9  0  0  4  50"
    " 49   4   0  0  9  6  58"
    " 50   1   2  0  0  8  61"
    " 51   7   4  0  5  1  61"
    " 52   3   3  0  0 10  56"
    " 53   1   0  3  0  8  59"
    " 54   9   0  7  0  0  60"
    " 55   8   0  0  4  6  57 59"
    " 56   3   0  0  0  2  57 58"
    " 57   9   1  0  0  3  61"
    " 58   3   0  8  0  8  60"
    " 59   1   0  2  0  1  62"
    " 60  10   0  2  0  2  62"
    " 61   7   0  6  6  6  62"
    " 62   0   0  0  0  0"
    ];
capacity = [13 15 15 14];

n = numel(j6021_4);
duration = zeros(1, n);
demand = zeros(n, 4);
successors = cell(1, n);
for j = 1:n
    numbers = sscanf(char(j6021_4(j)), "%d")';
    duration(j) = numbers(2);
    demand(j, :) = numbers(3:6);
    successors{j} = numbers(7:end);
end
predecessors = cell(1, n);
for j = 1:n
    predecessors{j} = [];
end
for j = 1:n
    for k = successors{j}
        predecessors{k}(end + 1) = j;
    end
end
project = struct("duration", duration, "demand", demand, "capacity", capacity);
project.predecessors = predecessors;
project.successors = successors;

% latest finish times with the critical path as the deadline
earliest_start = zeros(1, n);
for j = 1:n
    for i = predecessors{j}
        earliest_start(j) = max(earliest_start(j), earliest_start(i) + duration(i));
    end
end
latest_finish = repmat(earliest_start(n), 1, n);
for j = n:-1:1
    for k = successors{j}
        latest_finish(j) = min(latest_finish(j), latest_finish(k) - duration(k));
    end
end
problem = ypea.Problem( ...
    vars=ypea.Permutation("order", n=n - 2), ...
    objective=@(sol) makespan(sol.order, project), ...
    name="j6021_4", ...
    optimum=95);
start = sampled_orders(100, 0, project, latest_finish);
alg = ypea.GA(space="native", x0=start, max_nfe=20000);
result = alg.solve(problem, seed=3);
gap = 100 * (result.best.obj_value - problem.optimum) / problem.optimum;
fprintf("%s: makespan %g, optimum %d, gap %.1f%%\n", problem.name, result.best.obj_value, problem.optimum, gap)
if out ~= ""
    if ~isfolder(out)
        mkdir(out);
    end
    fig = plot_schedule(problem, result, project);
    exportgraphics(fig, fullfile(out, "project-schedule.png"));
end

function span = makespan(order, project)
start = schedule(order, project);
span = start(end);  % the start of the end activity
end

function start = schedule(order, project)
% Start times from an order of the 60 activities, then one forward and backward improvement.
n = numel(project.duration);
priority = zeros(1, n);
for position = 1:numel(order)
    priority(order(position) + 1) = position;  % item i is activity i + 1
end
priority(n) = n;
start = serial_sgs(priority, project.predecessors, project.successors, project);

% shift right: schedule backward, the latest finish first
latest_finish_first = -(start + project.duration);
reversed_start = serial_sgs(latest_finish_first, project.successors, project.predecessors, project);

% shift left again: the earliest start first
earliest_start_first = max(reversed_start) - reversed_start - project.duration;
start = serial_sgs(earliest_start_first, project.predecessors, project.successors, project);
end

function start = serial_sgs(priority, before, after, project)
% Schedule the activities one at a time, the eligible one with the lowest priority first,
% each as early as the activities before it and the free resources allow.
duration = project.duration;
n = numel(duration);
free = repmat(project.capacity(:), 1, sum(duration));  % free(r, day + 1): units of resource r still free on that day
start = zeros(1, n);
waiting = zeros(1, n);
eligible = [];  % activities whose activities before are all scheduled
for j = 1:n
    waiting(j) = numel(before{j});
    if waiting(j) == 0
        eligible(end + 1) = j;
    end
end
while ~isempty(eligible)
    % the lowest priority first, and the lower number on a tie
    pick = 1;
    for i = 2:numel(eligible)
        smaller = priority(eligible(i)) < priority(eligible(pick));
        tie = priority(eligible(i)) == priority(eligible(pick)) && eligible(i) < eligible(pick);
        if smaller || tie
            pick = i;
        end
    end
    j = eligible(pick);
    eligible(pick) = [];

    t = 0;
    for i = before{j}
        t = max(t, start(i) + duration(i));
    end
    day = t;
    while day < t + duration(j)  % check each day, and start again after a shortage
        if all(project.demand(j, :)' <= free(:, day + 1))
            day = day + 1;
        else
            t = day + 1;
            day = t;
        end
    end
    days = t + 1:t + duration(j);
    free(:, days) = free(:, days) - project.demand(j, :)';
    start(j) = t;
    for k = after{j}
        waiting(k) = waiting(k) - 1;
        if waiting(k) == 0
            eligible(end + 1) = k;
        end
    end
end
end

function orders = sampled_orders(count, seed, project, latest_finish)
% Random orders that tend to put activities with an early latest finish first.
generator = ypea.Rng(seed);
n = numel(project.duration);
orders = cell(1, count);
for c = 1:count
    waiting = zeros(1, n);
    for j = 1:n
        waiting(j) = numel(project.predecessors{j});
    end
    candidates = 1;
    order = [];
    while ~isempty(candidates)
        weights = latest_finish(candidates);
        weights = max(weights) - weights + 1;
        weights = weights / sum(weights);
        pick = generator.choice(numel(candidates), 1, weights);
        j = candidates(pick);
        candidates(pick) = [];
        if j > 1 && j < n
            order(end + 1) = j - 1;
        end
        for k = project.successors{j}
            waiting(k) = waiting(k) - 1;
            if waiting(k) == 0
                candidates(end + 1) = k;
            end
        end
    end
    orders{c} = struct("order", order);
end
end

function fig = plot_schedule(problem, result, project)
% The use of each resource per day in the best schedule, at or below its capacity.
start = schedule(result.best.solution.order, project);
finish = start(end);
days = 0:finish - 1;
colors = lines(numel(project.capacity));
n_resources = numel(project.capacity);

fig = figure(Position=[100 100 800 600]);
layout = tiledlayout(fig, n_resources, 1, TileSpacing="compact");
for r = 1:n_resources
    ax = nexttile(layout);
    hold(ax, "on")
    use = zeros(1, finish);
    for j = 1:numel(project.duration)
        running = start(j) + 1:start(j) + project.duration(j);
        use(running) = use(running) + project.demand(j, r);
    end
    bar(ax, days + 0.5, use, 1, FaceColor=colors(r, :), FaceAlpha=0.7, EdgeColor="none");
    yline(ax, project.capacity(r), "--", sprintf("capacity %d", project.capacity(r)), Color="black", ...
        LabelHorizontalAlignment="right");
    ylim(ax, [0, max(project.capacity) + 2])
    xlim(ax, [0, finish])
    ylabel(ax, sprintf("resource %d", r))
    if r == 1
        title(ax, sprintf("%s: %d-day schedule", problem.name, finish), Interpreter="none")
    end
    if r < n_resources
        xticklabels(ax, [])
    else
        xticks(ax, [0:20:finish - 10, finish])  % the last tick is the project end
        xlabel(ax, "day")
    end
end
ylabel(layout, "units in use per day")
end
