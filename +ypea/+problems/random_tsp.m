function p = random_tsp(n, varargin)
%RANDOM_TSP A TSP with n cities placed uniformly at random in a square.
%   p = ypea.problems.random_tsp(n, seed=[], size=100)
%
%   MATLAB draws its own cities, so the same seed gives a different
%   instance than the Python version. Pass the coordinates to
%   ypea.problems.tsp to build a given instance.
o = ypea.internal.parse_args(varargin, "seed", struct("seed", [], "size", 100), "ypea.problems.random_tsp");
rng = ypea.Rng(o.seed);
coords = rng.uniform(0, o.size, n, 2);
p = ypea.problems.tsp(coords, name="random_tsp" + n, source="random");
end
