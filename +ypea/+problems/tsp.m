function p = tsp(varargin)
%TSP A traveling salesman problem from city coordinates or a distance matrix.
%   p = ypea.problems.tsp(coords)
%   p = ypea.problems.tsp(distances=D, name="tsp", optimum=[], source="")
%
%   coords     City coordinates, n x 2. Without distances, the distances
%              are Euclidean. With distances, they are kept only for plotting.
%   distances  Distance matrix, n x n. It may be asymmetric: the tour goes
%              from tour(i) to tour(i + 1).
%   name, optimum (known optimal tour length), source (stored in info).
%
%   The variable is ypea.Permutation("tour", n), a tour of the cities 1 to n.
%   Its length includes the edge back from the last city to the first. The
%   problem is vectorized.
defaults = struct("coords", [], "distances", [], "name", "tsp", "optimum", [], "source", "");
o = ypea.internal.parse_args(varargin, ["coords", "distances"], defaults, "ypea.problems.tsp");
coords = o.coords;
D = o.distances;
if isempty(coords) && isempty(D)
    error("ypea:tsp", "Give coords or distances.");
end
if ~isempty(coords)
    coords = double(coords);
    if ~ismatrix(coords) || size(coords, 2) ~= 2
        error("ypea:tsp", "coords must be an n x 2 matrix, got size %s.", mat2str(size(coords)));
    end
end
if isempty(D)
    D = sqrt((coords(:, 1) - coords(:, 1)').^2 + (coords(:, 2) - coords(:, 2)').^2);
end
D = double(D);
n = size(D, 1);
if ~isequal(size(D), [n n]) || n < 2
    error("ypea:tsp", "distances must be a square matrix with n >= 2, got size %s.", mat2str(size(D)));
end
if ~isempty(coords) && size(coords, 1) ~= n
    error("ypea:tsp", "coords and distances have different numbers of cities.");
end
info = struct("source", string(o.source), "best_known", o.optimum, "coords", coords, "distances", D);
p = ypea.Problem(vars=ypea.Permutation("tour", n), objective=@tour_length, sense="min", ...
    vectorized=true, name=o.name, optimum=o.optimum, info=info);

    function len = tour_length(sol)
        % sol.tour has one tour per row
        t = sol.tour;
        idx = sub2ind([n n], t, circshift(t, -1, 2));
        len = sum(D(idx), 2);
    end
end
