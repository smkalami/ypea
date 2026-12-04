% Traveling salesman problem: eil51 and st70 of TSPLIB.
%
% A salesman visits every city once and returns to the start. The goal is the shortest tour.
% eil51 has 51 cities (optimum 426, Christofides and Eilon), st70 has 70 cities (optimum 675,
% Smith and Thompson). As in TSPLIB (EUC_2D), each distance is the Euclidean distance rounded
% to the nearest integer.
%
% Data: TSPLIB, G. Reinelt, "TSPLIB: A Traveling Salesman Problem Library", ORSA Journal on
% Computing 3(4), 376-384 (1991), http://comopt.ifi.uni-heidelberg.de/software/TSPLIB95/
%
%     tsp                   % solve both instances
%     out = "plots"; tsp    % also save the tours in the folder plots

if ~exist("out", "var")
    out = "";
end

% City coordinates as x y pairs, one city per line, in the TSPLIB order.
eil51 = [
    37 52
    49 49
    52 64
    20 26
    40 30
    21 47
    17 63
    31 62
    52 33
    51 21
    42 41
    31 32
    5 25
    12 42
    36 16
    52 41
    27 23
    17 33
    13 13
    57 58
    62 42
    42 57
    16 57
    8 52
    7 38
    27 68
    30 48
    43 67
    58 48
    58 27
    37 69
    38 46
    46 10
    61 33
    62 63
    63 69
    32 22
    45 35
    59 15
    5 6
    10 17
    21 10
    5 64
    30 15
    39 10
    32 39
    25 32
    25 55
    48 28
    56 37
    30 40
    ];

st70 = [
    64 96
    80 39
    69 23
    72 42
    48 67
    58 43
    81 34
    79 17
    30 23
    42 67
    7 76
    29 51
    78 92
    64 8
    95 57
    57 91
    40 35
    68 40
    92 34
    62 1
    28 43
    76 73
    67 88
    93 54
    6 8
    87 18
    30 9
    77 13
    78 94
    55 3
    82 88
    73 28
    20 55
    27 43
    95 86
    67 99
    48 83
    75 81
    8 19
    20 18
    54 38
    63 36
    44 33
    52 18
    12 13
    25 5
    58 85
    5 67
    90 9
    41 76
    25 76
    37 64
    56 63
    10 55
    98 7
    16 74
    89 60
    48 82
    81 76
    29 60
    17 22
    5 45
    79 70
    9 100
    17 82
    74 67
    10 68
    48 19
    83 86
    84 94
    ];

names = ["eil51", "st70"];
coordinates = {eil51, st70};
optima = ypea.problems.TSPLIB_OPTIMA();

problems = cell(1, numel(names));
results = cell(1, numel(names));
for i = 1:numel(names)
    problem = make_problem(names(i), coordinates{i}, optima(char(names(i))));
    alg = ypea.MMAS(heuristic=@closeness, max_nfe=100000);
    result = alg.solve(problem, seed=1);
    gap = 100 * (result.best.obj_value - problem.optimum) / problem.optimum;
    fprintf("%s: length %g, optimum %d, gap %.1f%%\n", names(i), result.best.obj_value, problem.optimum, gap)
    problems{i} = problem;
    results{i} = result;
end

if out ~= ""
    if ~isfolder(out)
        mkdir(out);
    end
    fig = plot_tours(problems, results);
    exportgraphics(fig, fullfile(out, "tsp-tours.png"));
end

function problem = make_problem(name, coords, optimum)
distances = ypea.problems.tsplib_distances(coords, "EUC_2D");  % rounded to the nearest integer
problem = ypea.problems.tsp(coords, distances=distances, name=name, optimum=optimum, source="TSPLIB " + name);
end

function heuristic = closeness(problem)
% The ant heuristic: 1 / distance from each city to each next city.
distances = problem.info.distances;
n = size(distances, 1);
heuristic = struct("tour", 1 ./ (distances + eye(n)));  % the diagonal is never used
end

function alg = two_opt()
% A 2-opt local search: hill climbing that reverses a part of the tour, until no move helps.
% Not used above: pass it to ypea.GA as local_search to try a memetic algorithm instead.
moves = struct("Permutation", "inversion");
alg = ypea.HillClimbing(moves=moves, restart=false);
end

function fig = plot_tours(problems, results)
% The best tour of each instance, side by side.
fig = figure(Position=[100 100 450 * numel(problems), 450]);
layout = tiledlayout(fig, 1, numel(problems));
for i = 1:numel(problems)
    problem = problems{i};
    result = results{i};
    ax = nexttile(layout);
    ypea.problems.plot_tour(problem, result, ax);
    len = result.best.obj_value;
    gap = 100 * (len - problem.optimum) / problem.optimum;
    title(ax, sprintf("%s, length %g (%.1f%% above optimum)", problem.name, len, gap))
    xticks(ax, [])
    yticks(ax, [])
end
end
