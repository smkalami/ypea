function f = styblinski_tang(x)
%STYBLINSKI_TANG 0.5 sum (x_i^4 - 16 x_i^2 + 5 x_i). Jamil and Yang (2013).
%   The minimum is about -39.166166 d at x_i = -2.903534.
f = 0.5 * sum(x.^4 - 16 * x.^2 + 5 * x, 2);
end
