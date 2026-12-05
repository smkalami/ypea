% System identification with structure selection: which terms does the model need?
%
% A nonlinear dynamic system is driven by a slowly changing random input u, and random noise
% enters its dynamics at each step. The model is a sum of candidate terms (past outputs and inputs, their
% products and squares), and the search chooses which terms it has. The coefficients of each
% choice come from ordinary least squares, and the score is the Bayesian information criterion
% (BIC), which rewards a good fit and charges for every extra term.
%
% The data (in the data folder) were simulated with a known true model of five terms (see true_system):
%
%     y(t) = 0.7 y(t-1) + u(t-1) - u(t-2) + 0.3 y(t-1) u(t-1) - 0.2 y(t-2)^2 + noise
%
% With lags up to 2 there are 15 candidate terms and 2^15 = 32 768 structures, few enough to check
% them all. With lags up to 3 there are 28 terms and 2^28 (about 268 million) structures.
%
%     system_identification                   % solve and check
%     out = "plots"; system_identification    % also save a plot in the folder plots

if ~exist("out", "var")
    out = "";
end

% the data, from the data folder (see its README), the same in Python: 500 samples to fit the
% model, then 300 new samples to test it. They were made by slow_input and true_system, with noise
% of standard deviation 0.05.
folder = fullfile(fileparts(mfilename("fullpath")), "data");
estimation = readmatrix(fullfile(folder, "system_identification_estimation.csv"), NumHeaderLines=1);  % u, y
validation = readmatrix(fullfile(folder, "system_identification_validation.csv"), NumHeaderLines=1);
data = struct();
data.u_estimation = estimation(:, 1);
data.y_estimation = estimation(:, 2);
data.u_validation = validation(:, 1);
data.y_validation = validation(:, 2);

lags = [2 3];
budgets = [1000 3000];
for i = 1:numel(lags)
    max_lag = lags(i);
    [names, regressors, target] = candidate_terms(data.y_estimation, data.u_estimation, max_lag);
    problem = ypea.Problem( ...
        vars=ypea.Binary("terms", shape=numel(names)), ...
        objective=@(sol) bic(sol.terms == 1, regressors, target), ...
        name=sprintf("%d candidates", numel(names)));
    result = ypea.GA(max_nfe=budgets(i), space="native").solve(problem, seed=1);
    terms = result.best.solution.terms == 1;
    fprintf("%s: GA BIC %.2f, terms %s\n", problem.name, result.best.obj_value, term_list(names, terms))
    [terms, value] = forward_selection(regressors, target);
    fprintf("  forward selection BIC %.2f, terms %s\n", value, term_list(names, terms))
    [terms, value] = stepwise_selection(regressors, target);
    fprintf("  stepwise selection BIC %.2f, terms %s\n", value, term_list(names, terms))
    if max_lag == 2
        [terms, value] = exact_best(regressors, target);
        fprintf("  exact best BIC %.2f, terms %s\n", value, term_list(names, terms))
    end
    if out ~= "" && max_lag == 2
        if ~isfolder(out)
            mkdir(out);
        end
        fig = plot_validation(result, max_lag, data);
        exportgraphics(fig, fullfile(out, "system-identification.png"));
    end
end

function y = true_system(u, noise)
% The system that makes the data. The search does not know it.
y = zeros(numel(u), 1);
for t = 3:numel(u)
    y(t) = 0.7 * y(t - 1) + u(t - 1) - u(t - 2) + 0.3 * y(t - 1) * u(t - 1) - 0.2 * y(t - 2)^2 + noise(t);
end
end

function u = slow_input(generator, n)
% A random input that changes slowly: each step keeps 98 percent of the last value.
u = zeros(n + 200, 1);
for t = 2:n + 200
    u(t) = 0.98 * u(t - 1) + 0.1 * generator.standard_normal();
end
u = u(201:end);  % drop the start, so the input does not begin at 0
end

function [names, regressors, target] = candidate_terms(y, u, max_lag)
% Names and values of all candidate terms at each time t > max_lag.
%
% The terms are a constant, the lagged outputs and inputs, and all their products and squares.
% Returns the names, a (samples, terms) matrix and the outputs y(t) they should explain.
n = numel(y);
keys = strings(1, 0);
signals = zeros(n - max_lag, 0);
for lag = 1:max_lag
    keys(end + 1) = "y(t-" + lag + ")";
    signals(:, end + 1) = y(max_lag - lag + 1:n - lag);
end
for lag = 1:max_lag
    keys(end + 1) = "u(t-" + lag + ")";
    signals(:, end + 1) = u(max_lag - lag + 1:n - lag);
end

names = ["1", keys];
regressors = [ones(n - max_lag, 1), signals];
for i = 1:numel(keys)
    for j = i:numel(keys)
        if i == j
            names(end + 1) = keys(i) + "^2";
        else
            names(end + 1) = keys(i) + "*" + keys(j);
        end
        regressors(:, end + 1) = signals(:, i) .* signals(:, j);
    end
end
target = y(max_lag + 1:end);
end

function y = simulate(terms, coefficients, u, max_lag)
% Run a model (a mask of candidate terms) over the input u, feeding back its own past outputs.
y = zeros(numel(u), 1);
for t = max_lag + 1:numel(u)
    [~, row] = candidate_terms(y(t - max_lag:t), u(t - max_lag:t), max_lag);
    y(t) = row(1, terms) * coefficients;
end
end

function coefficients = fit(terms, regressors, target)
% Least squares coefficients of the chosen terms (a logical mask).
coefficients = lsqminnorm(regressors(:, terms), target);
end

function value = bic(terms, regressors, target)
% Bayesian information criterion of a structure: lower is better.
n = numel(target);
k = sum(terms);
if k == 0
    residual = target;
else
    residual = target - regressors(:, terms) * fit(terms, regressors, target);
end
rss = residual' * residual;
value = n * log(rss / n) + k * log(n);
end

function [best_terms, best_value] = exact_best(regressors, target)
% The best structure by checking every one (2^15 for max_lag 2). Returns the mask and its BIC.
%
% Each structure is fitted through the normal equations (regressors' regressors) coef =
% regressors' target, which give the same fit as least squares.
m = size(regressors, 2);
n = numel(target);
gram = regressors' * regressors;
projection = regressors' * target;
best_terms = false(1, m);
best_value = bic(best_terms, regressors, target);
for k = 1:m
    chosen = nchoosek(1:m, k);  % one structure per row, as term numbers
    for s = 1:size(chosen, 1)
        c = chosen(s, :);
        b = projection(c);
        coefficients = gram(c, c) \ b;
        rss = target' * target - b' * coefficients;
        value = n * log(rss / n) + k * log(n);
        if value < best_value
            best_terms = false(1, m);
            best_terms(c) = true;
            best_value = value;
        end
    end
end
best_value = bic(best_terms, regressors, target);
end

function [best_terms, best_value] = forward_selection(regressors, target)
% Classic forward selection: add the term that helps most, one at a time, until every term is in.
%
% Returns the structure with the lowest BIC along the way. Stopping at the first step that does
% not help would never do better.
m = size(regressors, 2);
terms = false(1, m);
best_terms = terms;
best_value = bic(terms, regressors, target);
while ~all(terms)
    step_term = 0;
    step_value = Inf;
    for j = find(~terms)
        terms(j) = true;
        trial = bic(terms, regressors, target);
        terms(j) = false;
        if trial < step_value
            step_term = j;
            step_value = trial;
        end
    end
    terms(step_term) = true;
    if step_value < best_value
        best_terms = terms;
        best_value = step_value;
    end
end
end

function [terms, value] = stepwise_selection(regressors, target)
% Classic stepwise selection from the full model: add or drop the one term that helps most,
% until no single change helps.
m = size(regressors, 2);
terms = true(1, m);
value = bic(terms, regressors, target);
while true
    best_term = 0;
    best_value = value;
    for j = 1:m
        terms(j) = ~terms(j);
        trial = bic(terms, regressors, target);
        terms(j) = ~terms(j);
        if trial < best_value
            best_term = j;
            best_value = trial;
        end
    end
    if best_term == 0
        return
    end
    terms(best_term) = ~terms(best_term);
    value = best_value;
end
end

function listing = term_list(names, terms)
listing = "[" + strjoin("'" + names(terms) + "'", ", ") + "]";
end

function y = free_run(terms, max_lag, data)
% Fit the structure on the estimation data and simulate it on the validation input.
[~, regressors, target] = candidate_terms(data.y_estimation, data.u_estimation, max_lag);
coefficients = fit(terms, regressors, target);
y = simulate(terms, coefficients, data.u_validation, max_lag);
end

function fig = plot_validation(result, max_lag, data)
% Free-run prediction of the best structure on the validation data.
best = result.best.solution.terms == 1;
n_validation = numel(data.u_validation);
t = 0:n_validation - 1;

fig = figure(Position=[100 100 750 500]);
layout = tiledlayout(fig, 32, 1);
ax_u = nexttile(layout, 1, [10 1]);
plot(ax_u, t, data.u_validation, Color=[0.5 0.5 0.5]);
ylabel(ax_u, "input u")
ax_y = nexttile(layout, 11, [22 1]);
hold(ax_y, "on")
prediction = free_run(best, max_lag, data);
rms_error = sqrt(mean((prediction - data.y_validation).^2));
plot(ax_y, t, data.y_validation, Color=[0 0 0 0.35], LineWidth=1.8, DisplayName="measured output");
plot(ax_y, t, prediction, Color=[0.12 0.47 0.71], LineWidth=1.2, ...
    DisplayName=sprintf("model selected by %s", result.algorithm));
title(ax_y, sprintf("Free-run prediction on %d validation samples, RMS error %.3f", n_validation, rms_error))
xlabel(ax_y, "time step (validation data)")
ylabel(ax_y, "output y")
legend(ax_y, Location="northwest", FontSize=8)
linkaxes([ax_u ax_y], "x")
end
