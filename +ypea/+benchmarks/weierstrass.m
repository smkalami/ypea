function f = weierstrass(x)
%WEIERSTRASS Weierstrass with a = 0.5, b = 3 and k_max = 20. CEC 2017 technical report.
%   x has one point per row (n x d). f is n x 1.
f = sum(part(x) - part(0), 2);  % the terms cancel exactly at x = 0
end

function s = part(x)
s = zeros(size(x));
for k = 0:20
    s = s + 0.5^k * cos(2 * pi * 3^k * (x + 0.5));
end
end
