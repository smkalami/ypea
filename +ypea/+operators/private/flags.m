function flag = flags(rng, n, m, rate)
% Elements to change: each with probability rate, and at least one per row (n x m).
flag = rng.random(n, m) < rate;
flag(sub2ind([n, m], (1:n)', rng.index(m, n, 1))) = true;
end
