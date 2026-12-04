% Portfolio selection with a cardinality constraint: return against risk.
%
% An investor splits a budget among assets. A higher expected return comes with a higher risk
% (the variance of the return, after Markowitz), so there is no single best portfolio, but a
% front of best trade-offs. Real portfolios also hold a limited number of assets: here exactly 10
% of the 31 assets of the Hang Seng data, each with at least 1 percent of the budget, as in Chang,
% Meade, Beasley and Sharaiha (2000).
%
% Data: OR-Library (J. E. Beasley, MIT license), files port1 and portef1, in ypea as
% ypea.problems.port1(). The unconstrained efficient frontier (any number of assets) is the
% reference: the front with 10 assets lies on it or slightly below it.
%
%     portfolio                   % solve with NSGA-II
%     out = "plots"; portfolio    % also save a plot in the folder plots

if ~exist("out", "var")
    out = "";
end

n_assets = 10;  % assets in the portfolio
min_share = 0.01;  % smallest share of the budget for a held asset

[mean_return, cov_matrix, frontier] = ypea.problems.port1();
reference = [frontier(:, 2), -frontier(:, 1)];  % (variance, -return)
problem = ypea.Problem( ...
    vars={
        ypea.Selection("assets", n=numel(mean_return), k=n_assets)
        ypea.Real("share", shape=n_assets, lb=0, ub=1)
    }, ...
    objective=@(sol) risk_and_return(sol, mean_return, cov_matrix, min_share), ...
    n_obj=2, ...
    vectorized=true, ...
    name="port1", ...
    info=struct("pareto_front", reference));  % for experiments: the unconstrained frontier as the reference
result = ypea.NSGAII(max_nfe=100000).solve(problem, seed=1);
disp(result.summary())
fprintf("IGD against the unconstrained frontier: %.4f\n", front_igd(result.front.obj_values, reference))
if out ~= ""
    if ~isfolder(out)
        mkdir(out);
    end
    fig = plot_front(result, frontier, n_assets);
    exportgraphics(fig, fullfile(out, "portfolio.png"));
end

function w = weights(share, min_share)
% Turn free shares in [0, 1] into weights that sum to 1, each at least min_share.
n_assets = size(share, 2);
all_zero = sum(share, 2) == 0;
share(all_zero, :) = 1;  % all zero: equal shares
total = sum(share, 2);
w = min_share + (1 - n_assets * min_share) * share ./ total;
end

function f = risk_and_return(sol, mean_return, cov_matrix, min_share)
% For a batch of portfolios: the variance (minimized) and the negative mean return
% (minimized, so the return is maximized).
held = sol.assets;  % (n, n_assets) numbers of the held assets
w = weights(sol.share, min_share);  % (n, n_assets)
expected = sum(w .* mean_return(held), 2);
n = size(held, 1);
variance = zeros(n, 1);
for i = 1:n
    variance(i) = w(i, :) * cov_matrix(held(i, :), held(i, :)) * w(i, :)';
end
f = [variance, -expected];
end

function score = front_igd(front_values, reference)
% IGD of a front against the unconstrained frontier, with both objectives scaled to [0, 1]
% by the range of the frontier. Lower is better, 0 would lie exactly on it.
low = min(reference, [], 1);
high = max(reference, [], 1);
score = ypea.indicators.igd((front_values - low) ./ (high - low), (reference - low) ./ (high - low));
end

function fig = plot_front(result, frontier, n_assets)
values = result.front.obj_values;
risk = values(:, 1);
mean_percent = -100 * values(:, 2);  % in percent
fig = figure(Position=[100 100 650 450]);
ax = axes(fig);
hold(ax, "on")
plot(ax, frontier(:, 2), 100 * frontier(:, 1), Color=[0.5 0.5 0.5], LineWidth=1.5, ...
    DisplayName="unconstrained frontier");
scatter(ax, risk, mean_percent, 4, [0.12 0.47 0.71], "filled", ...
    DisplayName=sprintf("%d assets, %s", n_assets, result.algorithm));
[~, top] = max(mean_percent);
text(ax, risk(top), mean_percent(top) - 0.05, ["highest return found", sprintf("with %d assets", n_assets)], ...
    HorizontalAlignment="center", VerticalAlignment="top");
xlabel(ax, "risk (variance of the weekly return)")
ylabel(ax, "mean weekly return (%)")
legend(ax, Location="southeast")
end
