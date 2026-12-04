function f = quartic(x)
%QUARTIC Quartic without noise: sum i x_i^4. Yao et al. (1999) f7.
%   x has one point per row (n x d). f is n x 1.
i = 1:size(x, 2);
f = sum(i .* x.^4, 2);
end
