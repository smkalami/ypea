function f = salomon(x)
%SALOMON 1 - cos(2 pi r) + 0.1 r with r = ||x||. Jamil and Yang (2013).
%   x has one point per row (n x d). f is n x 1.
r = sqrt(sum(x.^2, 2));
f = 1 - cos(2 * pi * r) + 0.1 * r;
end
