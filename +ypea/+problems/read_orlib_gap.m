function problems = read_orlib_gap(path, sense)
%READ_ORLIB_GAP Read an OR-Library GAP file (gap1 to gap12, gapa to gapd).
%   problems = ypea.problems.read_orlib_gap(path, sense="max") returns a cell
%   array of ypea.Problem.
%
%   The file holds several problems: for each, m and n, the m x n cost
%   matrix, the m x n resource matrix and the m capacities. gap1 to gap12
%   are usually solved as maximization problems (the default here), and
%   their problems get the optimum from ypea.problems.ORLIB_GAP_OPTIMA. The
%   type A to D files are minimization problems, so read them with
%   sense="min". Problems are named as in OR-Library, for example "c515-1"
%   (5 machines, 15 jobs, number 1).
if nargin < 2
    sense = "max";
end
sense = string(sense);
t = sscanf(fileread(path), "%f");
[~, stem] = fileparts(path);
optima = ypea.problems.ORLIB_GAP_OPTIMA();
count = t(1);
pos = 2;
problems = cell(1, count);
sizes = containers.Map();
for k = 1:count
    m = t(pos);
    n = t(pos + 1);
    pos = pos + 2;
    need = 2 * m * n + m;
    if pos + need - 1 > numel(t)
        error("ypea:read", "%s: problem %d is incomplete.", path, k);
    end
    cost = reshape(t(pos:pos + m * n - 1), n, m)';  % the file lists the matrices row by row
    resource = reshape(t(pos + m * n:pos + 2 * m * n - 1), n, m)';
    capacity = t(pos + 2 * m * n:pos + need - 1)';
    pos = pos + need;
    key = sprintf("%d %d", m, n);
    if isKey(sizes, key)
        sizes(key) = sizes(key) + 1;
    else
        sizes(key) = 1;
    end
    name = sprintf("c%d%d-%d", m, n, sizes(key));
    optimum = [];
    if sense == "max" && isKey(optima, name)
        optimum = optima(name);
    end
    problems{k} = ypea.problems.gap(cost, resource, capacity, sense=sense, name=name, optimum=optimum, ...
        source="OR-Library " + string(stem) + " " + name);
end
end
