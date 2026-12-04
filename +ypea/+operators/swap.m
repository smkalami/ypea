function y = swap(x, i, j, ~)
%SWAP Swap the items at positions i and j of a row.
%   y = ypea.operators.swap(x, i, j, rng)
y = x;
y(i) = x(j);
y(j) = x(i);
end
