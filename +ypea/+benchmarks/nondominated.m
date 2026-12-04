function keep = nondominated(F)
%NONDOMINATED Logical column of the rows of F (minimized) that no other row dominates.
%   keep = ypea.benchmarks.nondominated(F), F with one point per row.
%   Repeated rows are kept.
n = size(F, 1);
keep = true(n, 1);
if n > 1 && size(F, 2) == 2
    % sort by f1, then f2: a row is dominated by an earlier row with a smaller f2, or with
    % the same f2 and a smaller f1
    [~, order] = sortrows(F, [1 2]);
    f1 = F(order, 1);
    f2 = F(order, 2);
    best = cummin(f2, 1);
    record = [true; f2(2:end) < best(1:end - 1)];
    first = cummax(record .* (1:n)', 1);  % the last record row so far
    prev = best(1:end - 1);
    at = f1(first(1:end - 1));
    dominated = (prev < f2(2:end)) | ((prev == f2(2:end)) & (at < f1(2:end)));
    keep(order(2:end)) = ~dominated;
    return
end
for i = 1:n
    keep(i) = ~any(all(F <= F(i, :), 2) & any(F < F(i, :), 2));
end
end
