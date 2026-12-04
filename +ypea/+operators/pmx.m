function child = pmx(p1, p2, i, j)
%PMX Partially mapped crossover (PMX) of two permutation rows.
%   child = ypea.operators.pmx(p1, p2, i, j) keeps p1(i+1:j) and places
%   the rest of p2 through the mapping between the two segments. The cut
%   points satisfy 0 <= i <= j <= n. Items are 1 to n.
n = numel(p1);
child = p2;
child(i + 1:j) = p1(i + 1:j);
where1 = zeros(1, n);
where1(p1) = 1:n;                     % position of each item in p1
inseg = false(1, n);
inseg(p1(i + 1:j)) = true;
outside = [1:i, j + 1:n];
for k = outside
    x = p2(k);
    while inseg(x)
        x = p2(where1(x));
    end
    child(k) = x;
end
end
