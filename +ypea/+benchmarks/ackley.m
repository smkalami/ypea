function f = ackley(x)
%ACKLEY 20 + e - 20 exp(-0.2 sqrt(mean x_i^2)) - exp(mean cos(2 pi x_i)). Yao et al. (1999) f10.
%   x has one point per row (n x d). f is n x 1.
f = 20 + exp(1) - 20 * exp(-0.2 * sqrt(mean(x.^2, 2))) - exp(mean(cos(2 * pi * x), 2));
end
