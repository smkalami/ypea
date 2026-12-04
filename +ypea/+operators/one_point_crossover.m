function [y1, y2] = one_point_crossover(x1, x2, rng)
%ONE_POINT_CROSSOVER The children swap the tails of the flattened parents after a random cut.
%   [y1, y2] = ypea.operators.one_point_crossover(x1, x2, rng). Each row
%   of the batch (one solution) is flattened in MATLAB's column order.
n = size(x1, 1);
a = reshape(x1, n, []);
b = reshape(x2, n, []);
m = size(a, 2);
if m < 2
    y1 = x1;
    y2 = x2;
    return
end
cut = rng.integers(1, m, n, 1);        % 1 to m - 1 elements stay before the cut
tail = (0:m - 1) >= cut;
c1 = a;
c2 = b;
c1(tail) = b(tail);
c2(tail) = a(tail);
y1 = reshape(c1, size(x1));
y2 = reshape(c2, size(x2));
end
