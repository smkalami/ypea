function t = TSPLIB_OPTIMA()
%TSPLIB_OPTIMA Optimal tour lengths from TSPLIB (TSP-BEST.html), by instance name.
%   t = ypea.problems.TSPLIB_OPTIMA() is a containers.Map, for example
%   t("berlin52") is 7542.
names = ["att48", "bayg29", "bays29", "berlin52", "burma14", "eil51", "eil76", "gr17", "gr21", "gr24", ...
    "kroA100", "pr76", "st70", "ulysses16", "ulysses22"];
values = [10628 1610 2020 7542 3323 426 538 2085 2707 1272 21282 108159 675 6859 7013];
t = containers.Map(cellstr(names), num2cell(values));
end
