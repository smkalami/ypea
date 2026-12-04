function f = griewank(x)
%GRIEWANK sum x_i^2 / 4000 - prod cos(x_i / sqrt(i)) + 1. Jamil and Yang (2013).
%   x has one point per row (n x d). f is n x 1.
i = 1:size(x, 2);
f = sum(x.^2, 2) / 4000 - prod(cos(x ./ sqrt(i)), 2) + 1;
end
