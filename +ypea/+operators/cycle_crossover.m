function child = cycle_crossover(p1, p2, ~, ~)
%CYCLE_CROSSOVER Cycle crossover (CX) of two permutation rows.
%   child = ypea.operators.cycle_crossover(p1, p2, i, j): alternate cycles
%   come from p1 and p2. The cut points are not used. Items are 1 to n.
n = numel(p1);
where1 = zeros(1, n);
where1(p1) = 1:n;
cycle = -ones(1, n);
c = 0;
for s = 1:n
    k = s;
    while cycle(k) < 0
        cycle(k) = c;
        k = where1(p2(k));
    end
    c = c + (cycle(s) == c);
end
child = p1;
odd = mod(cycle, 2) == 1;
child(odd) = p2(odd);
end
