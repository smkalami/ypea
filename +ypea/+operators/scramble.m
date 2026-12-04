function y = scramble(x, i, j, rng)
%SCRAMBLE Shuffle the segment between positions i and j of a row, both included.
%   y = ypea.operators.scramble(x, i, j, rng)
lo = min(i, j);
hi = max(i, j);
y = x;
segment = x(lo:hi);
y(lo:hi) = segment(rng.permutation(hi - lo + 1));
end
