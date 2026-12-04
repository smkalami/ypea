function fn = knapsack_objective(values, weights, capacity)
%KNAPSACK_OBJECTIVE Objective [f, g] = fn(sol) of a knapsack: total value and one constraint per row of weights.
%   sol.x has one solution per row.
fn = @objective;

    function [f, g] = objective(sol)
        x = double(sol.x);
        f = x * values';
        g = x * weights' - capacity;
    end
end
