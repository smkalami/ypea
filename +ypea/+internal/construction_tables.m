function [cons, tables] = construction_tables(problem, heuristic, pheromone, tour, order, algorithm)
%CONSTRUCTION_TABLES The construction of a problem and its heuristic tables, for the
%   ant colony algorithms and GRASP. heuristic is empty, a struct, or a function of
%   the problem that returns one of those. algorithm is the short name used in errors.
cons = ypea.internal.Construction(problem, pheromone, tour, order, algorithm);
h = heuristic;
if isa(h, "function_handle")
    h = h(problem);
end
ypea.internal.check(isempty(h) || isstruct(h), "the heuristic function must return empty or a struct.");
tables = cons.heuristic(h);
end
