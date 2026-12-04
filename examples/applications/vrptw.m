% Vehicle routing with time windows: Solomon's instance C101 with 25, 50 and 100 customers.
%
% A fleet of vehicles leaves a depot, serves every customer once and comes back. Each vehicle
% carries at most 200 units, and each customer must be served inside its time window: a vehicle
% that comes early waits, and one that would come late cannot serve the customer. Service takes
% 90 time units, and travel time equals the Euclidean distance. The goal is the shortest total
% distance.
%
% Best known values with double precision distances: 191.81 with 3 vehicles (25 customers),
% 363.25 with 5 vehicles (50 customers) and 828.94 with 10 vehicles (100 customers, Rochat and
% Taillard 1995). Exact methods (Kohl et al. 1999) proved 191.3, 362.4 and 827.3 with each arc
% truncated to one decimal.
%
% Data: M. M. Solomon, "Algorithms for the vehicle routing and scheduling problems with time
% window constraints," Operations Research 35(2), 1987, 254 to 265. The 25 and 50 customer
% instances are the first 25 and 50 customers of C101.
%
%     vrptw                   % solve the three instances
%     out = "plots"; vrptw    % also save route maps in the folder plots

if ~exist("out", "var")
    out = "";
end

% Solomon C101: the depot (row 0) and 100 customers, with
% number, x, y, demand, ready time, due date, service time
c101 = [
     0  40  50   0    0  1236   0
     1  45  68  10  912   967  90
     2  45  70  30  825   870  90
     3  42  66  10   65   146  90
     4  42  68  10  727   782  90
     5  42  65  10   15    67  90
     6  40  69  20  621   702  90
     7  40  66  20  170   225  90
     8  38  68  20  255   324  90
     9  38  70  10  534   605  90
    10  35  66  10  357   410  90
    11  35  69  10  448   505  90
    12  25  85  20  652   721  90
    13  22  75  30   30    92  90
    14  22  85  10  567   620  90
    15  20  80  40  384   429  90
    16  20  85  40  475   528  90
    17  18  75  20   99   148  90
    18  15  75  20  179   254  90
    19  15  80  10  278   345  90
    20  30  50  10   10    73  90
    21  30  52  20  914   965  90
    22  28  52  20  812   883  90
    23  28  55  10  732   777  90
    24  25  50  10   65   144  90
    25  25  52  40  169   224  90
    26  25  55  10  622   701  90
    27  23  52  10  261   316  90
    28  23  55  20  546   593  90
    29  20  50  10  358   405  90
    30  20  55  10  449   504  90
    31  10  35  20  200   237  90
    32  10  40  30   31   100  90
    33   8  40  40   87   158  90
    34   8  45  20  751   816  90
    35   5  35  10  283   344  90
    36   5  45  10  665   716  90
    37   2  40  20  383   434  90
    38   0  40  30  479   522  90
    39   0  45  20  567   624  90
    40  35  30  10  264   321  90
    41  35  32  10  166   235  90
    42  33  32  20   68   149  90
    43  33  35  10   16    80  90
    44  32  30  10  359   412  90
    45  30  30  10  541   600  90
    46  30  32  30  448   509  90
    47  30  35  10 1054  1127  90
    48  28  30  10  632   693  90
    49  28  35  10 1001  1066  90
    50  26  32  10  815   880  90
    51  25  30  10  725   786  90
    52  25  35  10  912   969  90
    53  44   5  20  286   347  90
    54  42  10  40  186   257  90
    55  42  15  10   95   158  90
    56  40   5  30  385   436  90
    57  40  15  40   35    87  90
    58  38   5  30  471   534  90
    59  38  15  10  651   740  90
    60  35   5  20  562   629  90
    61  50  30  10  531   610  90
    62  50  35  20  262   317  90
    63  50  40  50  171   218  90
    64  48  30  10  632   693  90
    65  48  40  10   76   129  90
    66  47  35  10  826   875  90
    67  47  40  10   12    77  90
    68  45  30  10  734   777  90
    69  45  35  10  916   969  90
    70  95  30  30  387   456  90
    71  95  35  20  293   360  90
    72  53  30  10  450   505  90
    73  92  30  10  478   551  90
    74  53  35  50  353   412  90
    75  45  65  20  997  1068  90
    76  90  35  10  203   260  90
    77  88  30  10  574   643  90
    78  88  35  20  109   170  90
    79  87  30  10  668   731  90
    80  85  25  10  769   820  90
    81  85  35  30   47   124  90
    82  75  55  20  369   420  90
    83  72  55  10  265   338  90
    84  70  58  20  458   523  90
    85  68  60  30  555   612  90
    86  66  55  10  173   238  90
    87  65  55  20   85   144  90
    88  65  60  30  645   708  90
    89  63  58  10  737   802  90
    90  60  55  10   20    84  90
    91  60  60  10  836   889  90
    92  67  85  20  368   441  90
    93  65  85  40  475   518  90
    94  65  82  10  285   336  90
    95  62  80  30  196   239  90
    96  60  80  10   95   156  90
    97  60  85  30  561   622  90
    98  58  75  20   30    84  90
    99  55  80  10  743   820  90
   100  55  85  20  647   726  90
    ];
capacity = 200;

% best known total distance (double precision) and its number of vehicles, for 25, 50 and 100 customers
sizes = [25 50 100];
best_known_distance = [191.81 363.25 828.94];
best_known_vehicles = [3 5 10];
budgets = [20000 50000 100000];

for s = 1:numel(sizes)
    n_customers = sizes(s);
    data = instance(c101, n_customers, capacity);
    problem = ypea.Problem( ...
        vars=ypea.Permutation("order", n=n_customers), ...
        objective=@(sol) split_tour(sol.order, data), ...
        outputs=1, ...  % split_tour also returns the routes
        name=sprintf("C101-%d", n_customers), ...
        optimum=best_known_distance(s));
    alg = ypea.MMAS(heuristic=struct("order", closeness(data)), max_nfe=budgets(s));
    result = alg.solve(problem, seed=1);
    [distance, routes] = split_tour(result.best.solution.order, data);
    gap = 100 * (round(distance, 2) - best_known_distance(s)) / best_known_distance(s);  % best known values have two decimals
    fprintf("%s: distance %.2f with %d vehicles, best known %g with %d, gap %.2f%%\n", ...
        problem.name, distance, numel(routes), best_known_distance(s), best_known_vehicles(s), gap)
    if out ~= ""
        if ~isfolder(out)
            mkdir(out);
        end
        fig = plot_routes(problem, result, data);
        exportgraphics(fig, fullfile(out, problem.name + "-routes.png"));
    end
end

function data = instance(c101, n_customers, capacity)
% The depot and the first n customers of C101. Row k + 1 holds customer k, and row 1 the depot.
rows = c101(1:n_customers + 1, :);
data = struct();
data.capacity = capacity;
data.xy = rows(:, 2:3);
data.distance = sqrt((data.xy(:, 1) - data.xy(:, 1)').^2 + (data.xy(:, 2) - data.xy(:, 2)').^2);
data.demand = rows(:, 4);
data.ready = rows(:, 5);
data.due = rows(:, 6);
data.service = rows(:, 7);
end

function [total, routes] = split_tour(order, data)
% Cut a giant tour into routes with the shortest total distance (Prins 2004).
%
% The giant tour lists every customer once. A route serves a run of consecutive customers of
% the tour. It is allowed when its load fits the capacity, every customer is served by its due
% date (a vehicle that comes early waits), and the vehicle is back at the depot before it
% closes. The best cut is a shortest path over the tour positions. Returns the total distance
% and the routes, one row of customer numbers each.
n = numel(order);
d = data.distance;
best = [0, Inf(1, n)];  % best(j + 1): the shortest distance that serves the first j customers
cut = ones(1, n + 1);  % cut(j + 1): where the last route of best(j + 1) starts

for i = 1:n  % a route that starts with the i-th customer of the tour
    load = 0;
    time = 0;
    route_length = 0;
    previous = 1;  % the depot
    for j = i:n
        customer = order(j) + 1;  % the row of this customer
        load = load + data.demand(customer);
        start = max(time + d(previous, customer), data.ready(customer));
        if load > data.capacity || start > data.due(customer)
            break  % more customers only make the route later and fuller
        end
        time = start + data.service(customer);
        route_length = route_length + d(previous, customer);
        previous = customer;
        if time + d(customer, 1) > data.due(1)
            break  % back at the depot too late
        end
        candidate = best(i) + route_length + d(customer, 1);
        if candidate < best(j + 1)
            best(j + 1) = candidate;
            cut(j + 1) = i;
        end
    end
end

routes = {};
j = n;
while j > 0
    i = cut(j + 1);
    routes = [{order(i:j)}, routes];
    j = i - 1;
end
total = best(n + 1);
end

function c = closeness(data)
% The ant heuristic: 1 / distance between two customers, for the next customer in the tour.
between = data.distance(2:end, 2:end);
between(logical(eye(size(between)))) = Inf;  % a customer never follows itself
c = 1 ./ between;
end

function fig = plot_routes(problem, result, data)
% A map of the best routes: the depot as a black square, one color per vehicle.
[distance, routes] = split_tour(result.best.solution.order, data);
xy = data.xy;
colors = lines(numel(routes));

fig = figure(Position=[100 100 600 550]);
ax = axes(fig);
hold(ax, "on")
for k = 1:numel(routes)
    route = routes{k} + 1;  % rows of the customers
    stops = [1, route, 1];
    color = colors(k, :);
    plot(ax, xy(stops, 1), xy(stops, 2), "-o", Color=color, MarkerSize=4, MarkerFaceColor=color);
    % an arrow on the way out shows the visit order
    halfway = (xy(1, :) + xy(route(1), :)) / 2;
    quiver(ax, xy(1, 1), xy(1, 2), halfway(1) - xy(1, 1), halfway(2) - xy(1, 2), 0, Color=color, ...
        MaxHeadSize=2, LineWidth=1.2);
    % the vehicle name just beyond the customer farthest from the depot
    distances = sqrt(sum((xy(route, :) - xy(1, :)).^2, 2));
    [largest, far_index] = max(distances);
    far = xy(route(far_index), :);
    away = 4 * (far - xy(1, :)) / largest;
    text(ax, far(1) + away(1), far(2) + away(2), sprintf("V%d", k), Color=color, FontSize=11, ...
        FontWeight="bold", HorizontalAlignment="center");
end
plot(ax, xy(1, 1), xy(1, 2), "s", Color="black", MarkerFaceColor="black", MarkerSize=10);
text(ax, xy(1, 1) + 1.5, xy(1, 2) - 1.5, "depot", VerticalAlignment="top");
axis(ax, "equal")
axis(ax, "padded")
title(ax, sprintf("%s: distance %.2f with %d vehicles", problem.name, distance, numel(routes)))
end
