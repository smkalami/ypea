function out = min_dist(a, b, plus)
% for each row of a, the smallest distance to the rows of b (plus: only where a is worse)
out = zeros(size(a, 1), 1);
for i = 1:size(a, 1)
    diff = a(i, :) - b;
    if plus
        diff = max(diff, 0);
    end
    out(i) = sqrt(min(sum(diff .^ 2, 2), [], 1));
end
end
