function r = round_even(x)
%ROUND_EVEN Round to the nearest integer, halves to the even one (as NumPy's round).
r = round(x);
half = abs(x - fix(x)) == 0.5;
r(half) = 2 * round(x(half) / 2);
end
