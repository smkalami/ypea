function f = rastrigin(x)
%RASTRIGIN sum x_i^2 + 10 (1 - cos(2 pi x_i)). Yao et al. (1999) f9.
%   x has one point per row (n x d). f is n x 1.
f = sum(x.^2 + 10 * (1 - cos(2 * pi * x)), 2);
end
