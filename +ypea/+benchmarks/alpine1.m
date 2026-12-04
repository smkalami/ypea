function f = alpine1(x)
%ALPINE1 sum |x_i sin(x_i) + 0.1 x_i|. Jamil and Yang (2013).
%   x has one point per row (n x d). f is n x 1.
f = sum(abs(x .* sin(x) + 0.1 * x), 2);
end
