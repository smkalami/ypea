function f = schwefel_2_22(x)
%SCHWEFEL_2_22 sum |x_i| + prod |x_i|. Jamil and Yang (2013).
%   x has one point per row (n x d). f is n x 1.
a = abs(x);
f = sum(a, 2) + prod(a, 2);
end
