function y = inversion(x, i, j, ~)
%INVERSION Reverse the segment between positions i and j of a row, both included.
%   y = ypea.operators.inversion(x, i, j, rng)
lo = min(i, j);
hi = max(i, j);
y = x;
y(lo:hi) = x(hi:-1:lo);
end
