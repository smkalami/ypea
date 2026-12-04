function f = quartic_noisy(x, rng)
%QUARTIC_NOISY Quartic with noise: sum i x_i^4 + U[0, 1). Yao et al. (1999) f7.
%   rng is a ypea.Rng. One uniform number is drawn per point.
f = ypea.benchmarks.quartic(x);
f = f + rng.random(size(f, 1));
end
