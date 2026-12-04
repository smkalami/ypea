function f = sum_squares(x)
%SUM_SQUARES sum i x_i^2. Jamil and Yang (2013).
%   x has one point per row (n x d). f is n x 1.
i = 1:size(x, 2);
f = sum(i .* x.^2, 2);
end
