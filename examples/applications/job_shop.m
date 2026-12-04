% Job shop scheduling: ft06 and ft10 of Fisher and Thompson (1963).
%
% Each job is a fixed sequence of operations, and each operation needs one machine for a given
% time. A machine does one operation at a time. The goal is the shortest makespan, the time when
% the last job ends. ft06 has 6 jobs on 6 machines (optimum 55), ft10 has 10 jobs on 10 machines
% (optimum 930, proved by Carlier and Pinson 1989).
%
% Data: OR-Library (J. E. Beasley, MIT license), file jobshop1.txt, contributed by D. C. Mattfeld
% and R. J. M. Vaessens.
%
%     job_shop                   % solve both instances
%     out = "plots"; job_shop    % also save a Gantt chart in the folder plots

if ~exist("out", "var")
    out = "";
end

% Each row is one job: pairs of (machine, processing time), in the order the job needs them.
% The data number the machines from 0.
ft06 = [
    2 1  0 3  1 6  3 7  5 3  4 6
    1 8  2 5  4 10 5 10 0 10 3 4
    2 5  3 4  5 8  0 9  1 1  4 7
    1 5  0 5  2 5  3 3  4 8  5 9
    2 9  1 3  4 5  5 4  0 3  3 1
    1 3  3 3  5 9  0 10 4 4  2 1
    ];

ft10 = [
    0 29 1 78 2 9  3 36 4 49 5 11 6 62 7 56 8 44 9 21
    0 43 2 90 4 75 9 11 3 69 1 28 6 46 5 46 7 72 8 30
    1 91 0 85 3 39 2 74 8 90 5 10 7 12 6 89 9 45 4 33
    1 81 2 95 0 71 4 99 6 9  8 52 7 85 3 98 9 22 5 43
    2 14 0 6  1 22 5 61 3 26 4 69 8 21 7 49 9 72 6 53
    2 84 1 2  5 52 3 95 8 48 9 72 0 47 6 65 4 6  7 25
    1 46 0 37 3 61 2 13 6 32 5 21 9 32 8 89 7 30 4 55
    2 31 0 86 1 46 5 74 4 32 6 88 8 19 9 48 7 36 3 79
    0 76 1 69 3 76 5 51 2 85 9 11 6 40 7 89 4 26 8 74
    1 85 0 13 2 61 6 7  8 64 9 76 5 47 3 52 4 90 7 45
    ];

names = ["ft06", "ft10"];
data = {ft06, ft10};
optima = [55 930];
budgets = [20000 300000];

for i = 1:numel(names)
    [machines, times] = read_instance(data{i});
    problem = ypea.Problem( ...
        vars=ypea.Permutation("order", n=numel(machines)), ...
        objective=@(sol) makespan(sol.order, machines, times), ...
        name=names(i), ...
        optimum=optima(i));
    alg = ypea.ILS(max_nfe=budgets(i));
    result = alg.solve(problem, seed=1);
    gap = 100 * (result.best.obj_value - problem.optimum) / problem.optimum;
    fprintf("%s: makespan %g, optimum %d, gap %.1f%%\n", names(i), result.best.obj_value, problem.optimum, gap)
    if out ~= ""
        if ~isfolder(out)
            mkdir(out);
        end
        fig = plot_gantt(problem, result, machines, times);
        exportgraphics(fig, fullfile(out, names(i) + "-gantt.png"));
    end
end

function [machines, times] = read_instance(rows)
% The machine (from 1) and the processing time of each operation, as two (jobs, machines) arrays.
machines = rows(:, 1:2:end) + 1;
times = rows(:, 2:2:end);
end

function starts = schedule(order, machines, times)
% Start time of every operation, from an order of operations.
%
% The order lists every operation once. Item i belongs to job mod(i - 1, n_jobs) + 1, and the
% k-th item of a job is its k-th operation. Each operation starts as early as possible: after the
% previous operation of its job, in the first idle gap on its machine that is long enough.
[n_jobs, n_machines] = size(machines);
starts = zeros(n_jobs, n_machines);
job_ready = zeros(1, n_jobs);
next_op = ones(1, n_jobs);
busy = cell(1, n_machines);  % for each machine, its [start end] intervals in time order
for m = 1:n_machines
    busy{m} = zeros(0, 2);
end

for item = order
    job = mod(item - 1, n_jobs) + 1;
    op = next_op(job);
    machine = machines(job, op);
    time = times(job, op);

    start = job_ready(job);
    intervals = busy{machine};
    position = size(intervals, 1) + 1;
    for i = 1:size(intervals, 1)
        if start + time <= intervals(i, 1)  % it fits in the idle gap before this interval
            position = i;
            break
        end
        start = max(start, intervals(i, 2));
    end

    busy{machine} = [intervals(1:position - 1, :); start, start + time; intervals(position:end, :)];
    starts(job, op) = start;
    job_ready(job) = start + time;
    next_op(job) = op + 1;
end
end

function span = makespan(order, machines, times)
starts = schedule(order, machines, times);
span = max(starts + times, [], "all");
end

function fig = plot_gantt(problem, result, machines, times)
% A Gantt chart of the best schedule, one row per machine and one color per job.
starts = schedule(result.best.solution.order, machines, times);
[n_jobs, n_machines] = size(machines);
colors = lines(n_jobs);

span = result.best.obj_value;
fig = figure(Position=[100 100 900, 45 * n_machines + 120]);
ax = axes(fig);
hold(ax, "on")
for job = 1:n_jobs
    for op = 1:n_machines
        machine = machines(job, op);
        start = starts(job, op);
        fill = colors(job, :);
        rectangle(ax, Position=[start, machine - 0.4, times(job, op), 0.8], FaceColor=fill, ...
            EdgeColor="white", LineWidth=0.5);
        if times(job, op) >= 0.03 * span  % the job ID only where it fits
            brightness = 0.299 * fill(1) + 0.587 * fill(2) + 0.114 * fill(3);
            text_color = [1 1 1];
            if brightness > 0.5
                text_color = [0 0 0];
            end
            text(ax, start + times(job, op) / 2, machine, sprintf("J%d", job), ...
                HorizontalAlignment="center", FontSize=8, Color=text_color);
        end
        if start + times(job, op) == span
            last_job = job;
            last_machine = machine;
        end
    end
end

xline(ax, span, "--", Color=[0.5 0.5 0.5]);
label = sprintf("J%d on M%d finishes at %g ", last_job, last_machine, span);
text(ax, span, 1, label, HorizontalAlignment="right");

yticks(ax, 1:n_machines)
yticklabels(ax, "M" + (1:n_machines))
ylim(ax, [0.4, n_machines + 0.6])
set(ax, YDir="reverse")
xlabel(ax, "time")
title(ax, sprintf("%s: makespan %g", problem.name, span))
end
