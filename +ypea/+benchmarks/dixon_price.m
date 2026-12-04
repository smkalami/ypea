function f = dixon_price(x)
%DIXON_PRICE (x_1 - 1)^2 + sum_{i>=2} i (2 x_i^2 - x_{i-1})^2. Jamil and Yang (2013).
%   The minimum 0 is at x_i = 2^(-(2^i - 2) / 2^i).
i = 2:size(x, 2);
f = (x(:, 1) - 1).^2 + sum(i .* (2 * x(:, 2:end).^2 - x(:, 1:end - 1)).^2, 2);
end
