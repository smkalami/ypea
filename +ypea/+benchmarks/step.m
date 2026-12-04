function f = step(x)
%STEP sum floor(x_i + 0.5)^2. Yao et al. (1999) f6.
%   The minimum 0 is reached on the whole cube [-0.5, 0.5)^d.
f = sum(floor(x + 0.5).^2, 2);
end
