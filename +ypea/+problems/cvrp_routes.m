function routes = cvrp_routes(problem, solution)
%CVRP_ROUTES The routes of a CVRP solution.
%   routes = ypea.problems.cvrp_routes(problem, solution) returns a 1 x k
%   cell array: routes{v} holds the customers (1 to n) of vehicle v in
%   their visiting order. Empty routes are kept. solution is a solution
%   struct or the permutation itself.
perm = solution;
if isstruct(solution)
    perm = solution.route;
end
n = problem.info.n_customers;
k = problem.info.n_vehicles;
vehicle = 1 + cumsum(perm > n);
routes = cell(1, k);
for v = 1:k
    routes{v} = perm(vehicle == v & perm <= n);
end
end
