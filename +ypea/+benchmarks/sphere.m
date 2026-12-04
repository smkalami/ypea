function f = sphere(x)
%SPHERE sum x_i^2. Yao et al. (1999) f1.
%   x has one point per row (n x d). f is n x 1.
f = sum(x.^2, 2);
end
