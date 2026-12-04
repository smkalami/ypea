% Graph coloring: the queen graphs of the DIMACS coloring benchmarks.
%
% Color the vertices of a graph so that no two neighbors share a color, with as few colors as
% possible. In the n by n queen graph the vertices are the squares of a chessboard, and two
% squares are neighbors when a queen on one attacks the other (same row, column or diagonal).
% queen6_6 needs 7 colors and queen8_8 needs 9 (the DIMACS coloring instances, and OEIS A088202).
%
% The model fixes the number of colors k and minimizes the number of conflicts (edges whose ends
% share a color). A coloring with 0 conflicts is a valid coloring with k colors. The search
% starts from the colors of DSATUR, a greedy rule, and lowers k while tabu search still finds a
% valid coloring.
%
%     graph_coloring                   % color queen6_6 and queen8_8
%     out = "plots"; graph_coloring    % also save the colored boards in the folder plots

if ~exist("out", "var")
    out = "";
end

% the fewest colors each queen graph needs (its chromatic number), for n = 1 to 9
chromatic_number = [1 0 0 0 5 7 7 9 10];  % only 5 to 9 are used here

sizes = [6 8];
for n = sizes
    greedy = max(dsatur(n * n, queen_graph(n)));
    [k, result] = fewest_colors(n, chromatic_number(n), 1000000, 6);
    fprintf("queen%d_%d: DSATUR %d colors, tabu search %d colors, chromatic number %d\n", ...
        n, n, greedy, k, chromatic_number(n))
    if out ~= "" && ~isempty(result)
        if ~isfolder(out)
            mkdir(out);
        end
        fig = plot_coloring(make_problem(n, k), result);
        exportgraphics(fig, fullfile(out, sprintf("queen%d_%d.png", n, n)));
    end
end

function edges = queen_graph(n)
% The edges of the n by n queen graph, one row [a b] per edge. Square r * n + c + 1 is row r,
% column c (both from 0).
edges = zeros(0, 2);
for a = 1:n * n
    for b = a + 1:n * n
        row_a = floor((a - 1) / n);
        col_a = mod(a - 1, n);
        row_b = floor((b - 1) / n);
        col_b = mod(b - 1, n);
        same_line = row_a == row_b || col_a == col_b;
        same_diagonal = abs(row_a - row_b) == abs(col_a - col_b);
        if same_line || same_diagonal
            edges(end + 1, :) = [a, b];
        end
    end
end
end

function count = conflicts(sol, edges)
% The number of edges whose two ends have the same color, for a batch of colorings.
color = sol.color;
same = color(:, edges(:, 1)) == color(:, edges(:, 2));
count = sum(same, 2);
end

function problem = make_problem(n, k)
% Color the n by n queen graph with k colors (1 to k), with as few conflicts as possible.
edges = queen_graph(n);
problem = ypea.Problem( ...
    vars=ypea.Integer("color", shape=n * n, lb=1, ub=k), ...
    objective=@(sol) conflicts(sol, edges), ...
    vectorized=true, ...
    name=sprintf("queen%d_%d, %d colors", n, n, k), ...
    optimum=0, ...
    info=struct("n", n, "k", k, "edges", edges));
end

function color = dsatur(n_vertices, edges)
% DSATUR (Brelaz 1979): color the vertex with the most distinct neighbor colors next.
%
% Ties go to the vertex with the most neighbors, then to the lowest number. Each vertex
% gets the lowest color its neighbors do not use. Colors start at 1.
neighbors = cell(1, n_vertices);
for v = 1:n_vertices
    neighbors{v} = [];
end
for e = 1:size(edges, 1)
    a = edges(e, 1);
    b = edges(e, 2);
    neighbors{a}(end + 1) = b;
    neighbors{b}(end + 1) = a;
end

color = zeros(1, n_vertices);  % 0: not colored yet
for step = 1:n_vertices
    best = 0;
    best_key = [0 0];
    for v = 1:n_vertices
        if color(v) > 0
            continue
        end
        neighbor_colors = unique(color(neighbors{v}));
        neighbor_colors = neighbor_colors(neighbor_colors > 0);
        key = [numel(neighbor_colors), numel(neighbors{v})];
        larger = key(1) > best_key(1) || (key(1) == best_key(1) && key(2) > best_key(2));
        if best == 0 || larger
            best = v;
            best_key = key;
        end
    end
    used = color(neighbors{best});
    c = 1;
    while ismember(c, used)
        c = c + 1;
    end
    color(best) = c;
end
end

function alg = tabu_search(max_nfe)
% only moves that recolor one vertex (as in TabuCol), and a tabu tenure shorter than the default [7 20]
alg = ypea.TabuSearch( ...
    moves=struct("color", "reset"), ...
    tenure=[2 10], ...
    max_nfe=max_nfe, ...
    target=0);
end

function [k, best] = fewest_colors(n, chromatic, max_nfe, seed)
% Start from the colors of DSATUR and lower k while tabu search finds a coloring without conflicts.
%
% It stops at the known chromatic number, since no valid coloring with fewer colors exists.
k = max(dsatur(n * n, queen_graph(n)));
best = [];
while k > chromatic
    result = tabu_search(max_nfe).solve(make_problem(n, k - 1), seed=seed);
    if result.best.obj_value > 0
        break
    end
    k = k - 1;
    best = result;
end
end

function fig = plot_coloring(problem, result)
% The board with each square in its color, and a red outline on squares in conflict.
n = problem.info.n;
k = problem.info.k;
edges = problem.info.edges;
color = result.best.solution.color;
bad = false(1, n * n);
for e = 1:size(edges, 1)
    a = edges(e, 1);
    b = edges(e, 2);
    if color(a) == color(b)
        bad(a) = true;
        bad(b) = true;
    end
end

palette = turbo(k);  % k distinct colors
fig = figure(Position=[100 100 55 * n + 100, 55 * n + 100]);
ax = axes(fig);
hold(ax, "on")
for v = 1:n * n
    row = floor((v - 1) / n);
    col = mod(v - 1, n);
    edge = [1 1 1];
    if bad(v)
        edge = [1 0 0];
    end
    fill = palette(color(v), :);
    rectangle(ax, Position=[col, n - 1 - row, 1, 1], FaceColor=fill, EdgeColor=edge, LineWidth=2);
    brightness = 0.299 * fill(1) + 0.587 * fill(2) + 0.114 * fill(3);
    text_color = [1 1 1];
    if brightness > 0.5
        text_color = [0 0 0];
    end
    text(ax, col + 0.5, n - 0.5 - row, string(color(v)), HorizontalAlignment="center", ...
        VerticalAlignment="middle", FontSize=11, Color=text_color);
end
xlim(ax, [0 n])
ylim(ax, [0 n])
axis(ax, "equal", "off")
title(ax, sprintf("queen%d_%d: %d colors, %g conflicts", n, n, k, result.best.obj_value), Interpreter="none")
end
