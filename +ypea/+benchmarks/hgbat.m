function f = hgbat(x)
%HGBAT |S^2 - T^2|^(1/2) + (0.5 S + T) / d + 0.5 with S = sum x_i^2, T = sum x_i.
%   CEC 2017 technical report. The minimum 0 is at x_i = -1.
d = size(x, 2);
s2 = sum(x.^2, 2);
s1 = sum(x, 2);
f = abs(s2.^2 - s1.^2).^0.5 + (0.5 * s2 + s1) / d + 0.5;
end
