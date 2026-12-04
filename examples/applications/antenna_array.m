% Antenna array design: thin a linear array to get the lowest side lobes.
%
% A linear array has 100 elements, half a wavelength apart, symmetric about its center. Each
% element is either on (fed with the same amplitude as the others) or off. The goal is the lowest
% peak side lobe level (PSLL): the highest point of the pattern outside the main beam, in dB below
% the main beam. The two edge elements stay on, so the array keeps its length and its beam width.
% With symmetry there are 49 free on or off choices, so 2^49 (about 5.6e14) designs.
%
% The full array, every element on, has a PSLL of -13.26 dB. The best published value for a
% symmetric 100-element array is -21.33 dB (Goudos and Sahalos 2016, biogeography-based
% optimization), which does not say whether the edge elements stay on.
%
%     antenna_array                   % solve with ILS
%     out = "plots"; antenna_array    % also save a plot in the folder plots

if ~exist("out", "var")
    out = "";
end

n_elements = 100;
half = n_elements / 2;  % elements on each side of the center
best_published = -21.33;  % dB, Goudos and Sahalos (2016)

% u = sin(angle from broadside), from 0 to 1. The pattern is symmetric, so half of it is enough.
u = linspace(0, 1, 2001);
pattern = pair_pattern(half, u);

problem = ypea.Problem( ...
    vars=ypea.Binary("on", shape=half - 1), ...
    objective=@(sol) peak_side_lobe(with_edge(sol.on), pattern), ...
    vectorized=true, ...
    name="thinned array");
result = ypea.ILS(max_nfe=200000).solve(problem, seed=0);
disp(result.summary())

best = with_edge(result.best.solution.on);
full_level = peak_side_lobe(ones(1, half), pattern);
fprintf("elements on: %d of %d\n", 2 * sum(best), n_elements)
fprintf("full array: %.2f dB, best published: %g dB\n", full_level, best_published)
if out ~= ""
    if ~isfolder(out)
        mkdir(out);
    end
    fig = plot_pattern(best, u, pattern);
    exportgraphics(fig, fullfile(out, "antenna-array.png"));
end

function p = pair_pattern(n_pairs, u)
% The pattern of each pair of elements at the angles u: one row per angle, one column per pair.
% With a spacing of half a wavelength, pair n (n = 1 at the center) adds 2 cos(pi (n - 0.5) u).
p = 2 * cos(pi * u(:) * ((1:n_pairs) - 0.5));
end

function af = array_factor(on, pattern)
% |AF(u)| of a batch of half arrays: one row per array, the center pair first.
af = abs(on * pattern');
end

function level = peak_side_lobe(on, pattern)
% Peak side lobe level in dB of a batch of half arrays, relative to the main beam.
af = array_factor(on, pattern);
% the main beam ends at the first null: the first point where the pattern rises again
rising = af(:, 2:end) > af(:, 1:end - 1);
[~, first_null] = max(rising, [], 2);
outside = (1:size(af, 2)) > first_null;
side_lobes = max(af .* outside, [], 2);
level = 20 * log10(side_lobes ./ af(:, 1));
end

function on = with_edge(inner)
% Add the edge element, always on, to the 49 free elements of each half array.
edge = ones(size(inner, 1), 1);
on = [inner, edge];
end

function fig = plot_pattern(best, u, pattern)
% The pattern of the best array against the full array, and the elements that are on.
half = numel(best);
n_elements = 2 * half;
all_on = ones(1, half);
fig = figure(Position=[100 100 700 480]);
layout = tiledlayout(fig, 6, 1);
ax = nexttile(layout, 1, [5 1]);
hold(ax, "on")

designs = {all_on, best};
labels = [sprintf("all %d elements on", n_elements), sprintf("thinned, %d on", 2 * sum(best))];
colors = {[0.5 0.5 0.5], [0.12 0.47 0.71]};
widths = [0.8 1.2];
for k = 1:2
    on = designs{k};
    af = array_factor(on, pattern);
    level = 20 * log10(max(af / af(1), 1e-4));
    peak = peak_side_lobe(on, pattern);
    plot(ax, u, level, Color=colors{k}, LineWidth=widths(k), ...
        DisplayName=sprintf("%s: peak side lobe %.2f dB", labels(k), peak));
    [~, first_null] = max(af(2:end) > af(1:end - 1));  % where the main beam ends, as in peak_side_lobe
    plot(ax, [u(first_null), 1], [peak, peak], "--", Color=colors{k}, LineWidth=1, HandleVisibility="off");
end
xlim(ax, [0 1])
ylim(ax, [-45 2])
xlabel(ax, "u = sin(angle from broadside)")
ylabel(ax, "pattern (dB)")
legend(ax, Location="northeast")

strip = nexttile(layout, 6);
elements = [fliplr(best), best];  % the whole array, left edge to right edge
hold(strip, "on")
bar(strip, find(elements == 1) - 1, ones(1, sum(elements == 1)), 1, FaceColor=colors{2}, EdgeColor="none");
bar(strip, find(elements == 0) - 1, ones(1, sum(elements == 0)), 1, FaceColor=[0.83 0.83 0.83], EdgeColor="none");
xline(strip, n_elements / 2 - 0.5, Color="black");  % the center of the array
xlim(strip, [-0.5, n_elements - 0.5])
xticks(strip, [0, n_elements / 4, 3 * n_elements / 4, n_elements - 1])
yticks(strip, [])
xlabel(strip, sprintf("element index (%d of %d on)", sum(elements), n_elements))
end
