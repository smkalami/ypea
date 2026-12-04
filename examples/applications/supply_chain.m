% Supply chain network design: which warehouses to open, by cost and by CO2 emissions.
%
% A company serves 40 customers from warehouses, and it can open a small or a large warehouse at
% each of 12 candidate sites, or leave the site closed. Each customer is served by its nearest open
% warehouse, and a warehouse cannot handle more than its capacity. Some sites run on green energy:
% they emit less, but cost more to open. The two goals are the total cost (opening plus transport)
% and the CO2 emissions (transport plus handling), so the answer is a front of trade-offs.
%
% The instance was generated (in Python) from a seed. With 3 choices at 12 sites there are 3^12 = 531 441
% designs, few enough to check them all: the script finds the exact front by brute force and
% compares the algorithms with it.
%
%     supply_chain                   % solve with NSGA-III and check
%     out = "plots"; supply_chain    % also save a plot in the folder plots

if ~exist("out", "var")
    out = "";
end

n_sites = 12;

% the instance: Python's, drawn with NumPy from seed 7, so both languages solve the same problem
chain = struct();
sites = [  % positions in km
    62.5095466604667 89.72138009695755
    77.56856902451935 22.520718999059184
    30.016628491122542 87.35534453962619
    0.5265304565574724 82.12284183827663
    79.70694287520462 46.79349528437208
    30.30324268193135 27.84256121007733
    25.48695876541246 44.50763058826466
    50.45482589579533 55.34973520744925
    99.55002834343927 79.26619192137531
    62.21792294411627 98.8960147681885
    21.530869823559897 16.021203385784453
    61.25396042730308 4.394200796138337
];
customers = [  % positions in km
    3.568027877359614 51.48888202713703
    46.620602532528906 91.71677731928523
    62.92262544910104 51.41176465995139
    49.68734353935042 24.751492202733083
    1.179402554250586 19.240214398531062
    69.20321208818392 20.06067239869952
    36.95363106022067 0.37342420520759534
    83.00477298017455 15.446108106143985
    26.759930456378545 88.03321539808286
    50.97908098684232 84.71502463658693
    63.97171669425262 74.17709473618571
    9.149560506304566 54.114382137648875
    50.777223630034996 87.13393766928806
    36.12640590141576 59.818406720721306
    5.925164234550362 38.76318011107287
    32.30363462582066 15.019972907045187
    81.63381038190757 37.944617155031246
    97.87478844112216 58.99916930106103
    60.50562538298513 63.79965807883322
    67.64502438127883 15.07880191683687
    44.03134671881875 23.956396182952332
    40.24982981039816 9.670409393174562
    96.78280510488214 21.500403735588
    67.1765162611285 30.04200814790703
    87.40770261495044 66.22147383384538
    13.161581580830573 84.50743208745529
    94.49481711449795 90.39167881959268
    56.97191478592772 14.54599537609269
    19.246349496833236 92.79056847445244
    55.23264876672638 18.055249844891165
    88.40568941964699 64.15717052224808
    56.969427447380795 37.62878361299201
    41.09552821571298 23.948921268184485
    3.805728669123909 87.6218808109271
    46.77302168140961 54.76351992137353
    32.21633097802251 75.13249198549279
    2.5196870801760363 37.218527256520396
    3.035029438411163 12.289210220500934
    96.71482353973677 65.77607300385144
    42.82202463894813 52.37401079104803
];
chain.demand = [31 53 44 27 12 39 23 44 53 27 55 35 36 48 49 55 59 17 30 56 25 10 38 47 47 50 42 16 52 30 52 50 58 10 53 41 34 49 57 35]';  % units per day
green = logical([0 1 1 1 1 1 0 0 1 1 0 0]);  % sites with green energy

% (customers, sites)
chain.distance = sqrt((customers(:, 1) - sites(:, 1)').^2 + (customers(:, 2) - sites(:, 2)').^2);

% by size: 0 closed, 1 small, 2 large (positions 1, 2 and 3 of these tables)
chain.opening_cost = [0 500 900];  % per day
chain.capacity = [0 400 1000];  % units per day
green_premium = 1.5;  % green sites cost 50 percent more to open
chain.premium = ones(1, n_sites);
chain.premium(green) = green_premium;
chain.handling_co2 = 0.4 * ones(1, n_sites);  % kg of CO2 per unit handled at each site
chain.handling_co2(green) = 0.05;
chain.transport_cost = 0.1;  % per unit and km
chain.transport_co2 = 0.002;  % kg per unit and km

problem = ypea.Problem( ...
    vars=ypea.Integer("size", shape=n_sites, lb=0, ub=2), ...
    objective=@(sol) design_objective(sol, chain), ...
    outputs=2, ...
    n_obj=2, ...
    vectorized=true, ...
    name="supply chain");
result = ypea.NSGAIII(max_nfe=20000, space="native").solve(problem, seed=1);
disp(result.summary())

true_front = exact_front(chain);
fprintf("exact front: %d designs, found %d\n", size(true_front, 1), ...
    points_found(result.front.obj_values, true_front))
if out ~= ""
    if ~isfolder(out)
        mkdir(out);
    end
    fig = plot_front(result, true_front);
    exportgraphics(fig, fullfile(out, "supply-chain.png"));
end

function [cost, co2, excess] = cost_and_co2(site_size, chain)
% Cost, CO2 and capacity excess of a batch of designs: site_size has one row per design.
[n, n_sites] = size(site_size);
cost = zeros(n, 1);
co2 = zeros(n, 1);
excess = zeros(n, 1);
for i = 1:n
    open_sites = find(site_size(i, :) > 0);
    if isempty(open_sites)  % a design with every site closed serves nobody
        cost(i) = Inf;
        co2(i) = Inf;
        excess(i) = Inf;
        continue
    end
    % each customer goes to its nearest open site
    [km, nearest] = min(chain.distance(:, open_sites), [], 2);
    served_by = reshape(open_sites(nearest), [], 1);  % the site of each customer, as a column
    load = accumarray(served_by, chain.demand, [n_sites, 1])';  % the demand each site handles

    level = site_size(i, :) + 1;  % the position of each size in the tables
    opening = sum(chain.opening_cost(level) .* chain.premium);
    transport = sum(km .* chain.demand);  % unit km

    cost(i) = opening + chain.transport_cost * transport;
    co2(i) = chain.transport_co2 * transport + sum(load .* chain.handling_co2);
    excess(i) = max(load - chain.capacity(level));  % <= 0 when every site has room
end
end

function [f, excess] = design_objective(sol, chain)
[cost, co2, excess] = cost_and_co2(sol.size, chain);
f = [cost, co2];
end

function front = exact_front(chain)
% The true front, by checking all 3^12 designs. Returns the (cost, CO2) of each front point.
n_sites = numel(chain.premium);
count = 3^n_sites;
values = zeros(0, 2);
chunk_size = 5000;
for first = 0:chunk_size:count - 1
    numbers = (first:min(first + chunk_size, count) - 1)';
    designs = zeros(numel(numbers), n_sites);  % the digits of each number in base 3
    for site = n_sites:-1:1
        designs(:, site) = mod(numbers, 3);
        numbers = floor(numbers / 3);
    end
    [cost, co2, excess] = cost_and_co2(designs, chain);
    feasible = excess <= 0;
    values = [values; cost(feasible), co2(feasible)];
end

% sort by cost, then keep each design that has less CO2 than every cheaper one
values = sortrows(values, [1 2]);
front = values(1, :);
for i = 2:size(values, 1)
    if values(i, 2) < front(end, 2)
        front(end + 1, :) = values(i, :);
    end
end
end

function found = points_found(front_values, true_front)
% How many points of the true front a run found.
found = 0;
for i = 1:size(true_front, 1)
    near = abs(front_values - true_front(i, :)) <= 1e-8 + 1e-5 * abs(true_front(i, :));  % as numpy's isclose
    if any(all(near, 2))
        found = found + 1;
    end
end
end

function fig = plot_front(result, true_front)
values = result.front.obj_values;
found = points_found(values, true_front);
fig = figure(Position=[100 100 650 450]);
ax = axes(fig);
hold(ax, "on")
plot(ax, true_front(:, 1), true_front(:, 2), "o", MarkerSize=9, Color=[0.5 0.5 0.5], ...
    DisplayName="exact front (all designs checked)");
plot(ax, values(:, 1), values(:, 2), "o", MarkerSize=3.5, Color=[0.12 0.47 0.71], ...
    MarkerFaceColor=[0.12 0.47 0.71], ...
    DisplayName=sprintf("%s: %d of %d exact points found", result.algorithm, found, size(true_front, 1)));

[~, cheapest] = min(values(:, 1));
[~, cleanest] = min(values(:, 2));
text(ax, values(cheapest, 1), values(cheapest, 2), sprintf("   lowest cost, %.0f kg/day", values(cheapest, 2)));
text(ax, values(cleanest, 1), values(cleanest, 2), sprintf("lowest CO2, %.0f kg/day   ", values(cleanest, 2)), ...
    HorizontalAlignment="right", VerticalAlignment="bottom");
xlabel(ax, "cost per day")
ylabel(ax, "CO2 per day (kg)")
legend(ax)
end
