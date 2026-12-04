function f = bent_cigar(x)
%BENT_CIGAR x_1^2 + 10^6 sum_{i>=2} x_i^2. CEC 2017 technical report.
%   x has one point per row (n x d). f is n x 1.
f = x(:, 1).^2 + 1e6 * sum(x(:, 2:end).^2, 2);
end
