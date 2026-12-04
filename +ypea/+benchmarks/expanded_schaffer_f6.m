function f = expanded_schaffer_f6(x)
%EXPANDED_SCHAFFER_F6 sum g(x_i, x_{i+1}) over the ring of coordinates. CEC 2017 technical report.
%   g(x, y) = 0.5 + (sin^2(sqrt(x^2 + y^2)) - 0.5) / (1 + 0.001 (x^2 + y^2))^2.
r2 = x.^2 + circshift(x, -1, 2).^2;
f = sum(0.5 + (sin(sqrt(r2)).^2 - 0.5) ./ (1 + 0.001 * r2).^2, 2);
end
