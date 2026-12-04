% Inventory control by simulation: the (s, S) policies of one warehouse and four retailers.
%
% A warehouse buys from a supplier and supplies four shops (retailers). Every day each location
% checks its inventory position (stock on hand plus stock on the way). When it is at or below its
% reorder point s, it orders up to its level S. Customers who find a shop empty buy elsewhere: their
% sales are lost. When the warehouse cannot fill all shop orders, it shares its stock in proportion
% to the orders. The cost per day is holding, ordering and lost sales, averaged over a simulation of
% random (Poisson) demand.
%
% The variables are s and the order size Q = S - s at each of the five locations. The objective
% is the mean cost over fixed demand scenarios (common random numbers), so it is deterministic.
%
%     inventory                   % solve with CMA-ES and check out of sample
%     out = "plots"; inventory    % also save a plot in the folder plots

if ~exist("out", "var")
    out = "";
end

setup = struct();
setup.n_retailers = 4;
setup.mean_demand = [4.0 6.0 8.0 10.0];  % customers per day at each shop
setup.warehouse_lead_time = 5;  % days from the supplier to the warehouse
setup.retailer_lead_time = 2;  % days from the warehouse to a shop

setup.warehouse_holding = 1.0;  % per unit and day, the same everywhere: the money tied up in stock
setup.retailer_holding = 1.0;
setup.warehouse_order_cost = 100.0;  % fixed cost per order
setup.retailer_order_cost = 20.0;
setup.lost_sale_cost = 20.0;  % per unit of demand not met

setup.warm_up = 30;  % days simulated before costs count
setup.days = 100;  % days with costs
setup.scenarios = 60;  % demand scenarios

% bounds of s and Q: the warehouse first, then the four shops
s_upper = [400 80 80 80 80];
q_upper = [400 100 100 100 100];

% each location tuned alone: a full grid search of (s, Q) for each shop as if the warehouse never ran
% short, then the warehouse tuned for those shops
tuned_alone_s = [105 9 13 17 21];
tuned_alone_q = [53 11 14 14 17];

demand = demand_scenarios(2026, setup.scenarios, setup);  % common random numbers: the same demand for every policy

problem = ypea.Problem( ...
    vars={
        ypea.Integer("s", lb=0, ub=s_upper)
        ypea.Integer("q", lb=1, ub=q_upper)
    }, ...
    objective=@(sol) simulate(sol.s, sol.q, demand, setup), ...
    vectorized=true, ...
    name="inventory");
result = ypea.CMAES(pop_size=50, max_nfe=10000).solve(problem, seed=1);
disp(result.summary())

best = result.best.solution;
fresh = demand_scenarios(99, 300, setup);  % demand the search has never seen
alone = simulate(tuned_alone_s, tuned_alone_q, fresh, setup);
found = simulate(best.s, best.q, fresh, setup);
fprintf("s = %s, Q = %s\n", mat2str(best.s), mat2str(best.q))
fprintf("out of sample: each tuned alone %.2f, CMA-ES %.2f per day\n", alone, found)
if out ~= ""
    if ~isfolder(out)
        mkdir(out);
    end
    fig = plot_costs(best.s, best.q, "CMA-ES", tuned_alone_s, tuned_alone_q, demand, setup);
    exportgraphics(fig, fullfile(out, "inventory.png"));
end

function demand = demand_scenarios(seed, scenarios, setup)
% Daily demand at each shop: (scenario, day, shop).
%
% Core MATLAB has no Poisson generator, so this multiplies uniform numbers until the product
% drops below exp(-mean) (Knuth's method), which is quick for small means like these.
generator = ypea.Rng(seed);
days = setup.warm_up + setup.days;
limit = repmat(reshape(exp(-setup.mean_demand), 1, 1, []), scenarios, days, 1);
demand = zeros(size(limit));
product = generator.random(size(limit));
active = product > limit;
while any(active(:))
    demand(active) = demand(active) + 1;
    product(active) = product(active) .* generator.random(nnz(active), 1);
    active = product > limit;
end
end

function cost_per_day = simulate(s, q, demand, setup, by_location)
% Mean cost per day of a batch of policies. s and q have one row per policy, warehouse first.
%
% Returns one value per policy, or one row with the cost of each location when by_location is true.
if nargin < 5
    by_location = false;
end
n = size(s, 1);
scenarios = size(demand, 1);
shops_count = setup.n_retailers;
s = reshape(s, n, 1, 5);  % broadcast over scenarios
big_s = s + reshape(q, n, 1, 5);

% stock on hand at the start: the order up to level S
warehouse = repmat(big_s(:, :, 1), 1, scenarios);  % (policy, scenario)
shops = repmat(big_s(:, :, 2:end), 1, scenarios, 1);  % (policy, scenario, shop)
% stock on the way, as ring buffers indexed by the day modulo the lead time
warehouse_pipe = zeros(n, scenarios, setup.warehouse_lead_time);
shop_pipe = zeros(n, scenarios, shops_count, setup.retailer_lead_time);

cost = zeros(n, scenarios, 1 + shops_count);
for day = 1:setup.warm_up + setup.days
    % deliveries arrive
    w = mod(day - 1, setup.warehouse_lead_time) + 1;
    r = mod(day - 1, setup.retailer_lead_time) + 1;
    warehouse = warehouse + warehouse_pipe(:, :, w);
    warehouse_pipe(:, :, w) = 0;
    shops = shops + shop_pipe(:, :, :, r);
    shop_pipe(:, :, :, r) = 0;

    % customers buy what is on the shelf, the rest is lost
    today = reshape(demand(:, day, :), 1, scenarios, shops_count);
    sold = min(shops, today);
    lost = today - sold;
    shops = shops - sold;

    % shops order up to S when their position is at or below s
    position = shops + sum(shop_pipe, 4);
    wanted = (big_s(:, :, 2:end) - position) .* (position <= s(:, :, 2:end));
    total = sum(wanted, 3);
    share = min(1.0, warehouse ./ max(total, 1.0));  % rationing when short
    shipped = floor(wanted .* share);
    warehouse = warehouse - sum(shipped, 3);
    shop_pipe(:, :, :, r) = shipped;  % arrives in retailer_lead_time days

    % the warehouse orders from the supplier in the same way
    position = warehouse + sum(warehouse_pipe, 3);
    ordered = (big_s(:, :, 1) - position) .* (position <= s(:, :, 1));
    warehouse_pipe(:, :, w) = ordered;

    if day > setup.warm_up
        cost(:, :, 1) = cost(:, :, 1) + setup.warehouse_holding * warehouse ...
            + setup.warehouse_order_cost * (ordered > 0);
        cost(:, :, 2:end) = cost(:, :, 2:end) + setup.retailer_holding * shops ...
            + setup.retailer_order_cost * (shipped > 0) + setup.lost_sale_cost * lost;
    end
end

per_location = reshape(mean(cost, 2) / setup.days, n, 1 + shops_count);
if by_location
    cost_per_day = per_location;
else
    cost_per_day = sum(per_location, 2);
end
end

function fig = plot_costs(s, q, label, tuned_alone_s, tuned_alone_q, demand, setup)
% Cost per day of each location, for the policy (s, q) and for the locations tuned alone.
alone = simulate(tuned_alone_s, tuned_alone_q, demand, setup, true);
found = simulate(s, q, demand, setup, true);
names = ["warehouse", "shop 1", "shop 2", "shop 3", "shop 4"];
fig = figure(Position=[100 100 650 400]);
ax = axes(fig);
bars = bar(ax, 1:5, [alone; found]', 0.8);
bars(1).FaceColor = [0.5 0.5 0.5];
bars(1).DisplayName = sprintf("tuned separately (%.1f per day)", sum(alone));
bars(2).FaceColor = [0.12 0.47 0.71];
bars(2).DisplayName = sprintf("tuned jointly with %s (%.1f per day)", label, sum(found));
for k = 1:2
    values = bars(k).YData;
    text(ax, bars(k).XEndPoints, values, compose("%.1f", values), HorizontalAlignment="center", ...
        VerticalAlignment="bottom", FontSize=8);
end
xticks(ax, 1:5)
xticklabels(ax, names)
ylabel(ax, "cost per day")
title(ax, sprintf("Joint tuning saves %.1f per day on the %d tuning scenarios", ...
    sum(alone) - sum(found), setup.scenarios))
legend(ax)
end
