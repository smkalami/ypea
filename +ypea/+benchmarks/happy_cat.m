function f = happy_cat(x)
%HAPPY_CAT |S - d|^(1/4) + (0.5 S + sum x_i) / d + 0.5 with S = sum x_i^2.
%   CEC 2017 technical report (Beyer and Finck 2012). The minimum 0 is at x_i = -1.
d = size(x, 2);
s2 = sum(x.^2, 2);
s1 = sum(x, 2);
f = abs(s2 - d).^0.25 + (0.5 * s2 + s1) / d + 0.5;
end
