function [v, W, c] = knapsack_data(values, weights, capacity)
%KNAPSACK_DATA Check the knapsack data: values 1 x n, weights m x n, capacity 1 x m.
v = reshape(double(values), 1, []);
W = double(weights);
if isvector(W)
    W = reshape(W, 1, []);
end
c = reshape(double(capacity), 1, []);
n = numel(v);
m = numel(c);
if ~isequal(size(W), [m n])
    error("ypea:knapsack", "Expected %d values, weights of size [%d %d] and %d capacities, got weights of size %s.", ...
        n, m, n, m, mat2str(size(W)));
end
end
