function [y1, y2] = uniform_crossover(x1, x2, rng)
%UNIFORM_CROSSOVER Each element comes from either parent with probability 1/2.
%   [y1, y2] = ypea.operators.uniform_crossover(x1, x2, rng) works on
%   batches of any shape and element type. rng is a ypea.Rng.
take = rng.random(size(x1)) < 0.5;
y1 = x1;
y2 = x2;
y1(take) = x2(take);
y2(take) = x1(take);
end
