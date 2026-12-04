function child = order_crossover(p1, p2, i, j)
%ORDER_CROSSOVER Order crossover (OX) of two permutation rows.
%   child = ypea.operators.order_crossover(p1, p2, i, j) keeps p1(i+1:j)
%   and fills the other positions with the remaining items in the order of
%   p2, starting after position j. The cut points satisfy 0 <= i <= j <= n.
n = numel(p1);
child = p1;
order = circshift(p2, -j, 2);
pos = circshift(1:n, -j, 2);
pos = pos(pos <= i | pos > j);
child(pos) = order(~ismember(order, p1(i + 1:j)));
end
