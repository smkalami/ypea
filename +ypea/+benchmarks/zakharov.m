function f = zakharov(x)
%ZAKHAROV sum x_i^2 + s^2 + s^4 with s = sum 0.5 i x_i. Jamil and Yang (2013).
%   x has one point per row (n x d). f is n x 1.
i = 1:size(x, 2);
s = sum(0.5 * i .* x, 2);
f = sum(x.^2, 2) + s.^2 + s.^4;
end
