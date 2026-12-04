function q = percentile(y, p)
% percentile p (0 to 100) of each column, by linear interpolation (NumPy's default method)
y = sort(y, 1);
n = size(y, 1);
pos = p / 100 * (n - 1) + 1;
lo = floor(pos);
hi = min(lo + 1, n);
q = y(lo, :) + (pos - lo) * (y(hi, :) - y(lo, :));
end
