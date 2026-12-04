function p = small_knapsack()
%SMALL_KNAPSACK A small 0/1 knapsack: 20 items, capacity 20, optimum 73.
%   info.x_opt holds an optimal solution.
values = [9 6 8 7 6 3 6 1 6 6 7 9 9 7 6 9 6 1 2 8];
weights = [5 8 2 5 6 1 6 4 1 5 2 2 2 2 2 1 6 3 5 7];
p = ypea.problems.knapsack(values, weights, 20, name="small_knapsack", optimum=73, ...
    source="YPEA toolbox example");
p.info.x_opt = [1 0 1 0 0 1 0 0 1 0 1 1 1 1 1 1 0 0 0 0];
end
