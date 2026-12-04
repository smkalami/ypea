function f = schwefel_1_2(x)
%SCHWEFEL_1_2 Double sum: sum_i (sum_{j<=i} x_j)^2. Jamil and Yang (2013).
%   x has one point per row (n x d). f is n x 1.
f = sum(cumsum(x, 2).^2, 2);
end
