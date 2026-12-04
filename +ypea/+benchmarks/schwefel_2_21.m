function f = schwefel_2_21(x)
%SCHWEFEL_2_21 max |x_i|. Jamil and Yang (2013).
%   x has one point per row (n x d). f is n x 1.
f = max(abs(x), [], 2);
end
