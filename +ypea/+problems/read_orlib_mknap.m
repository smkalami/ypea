function problems = read_orlib_mknap(path)
%READ_ORLIB_MKNAP Read an OR-Library multidimensional knapsack file (mknap1, mknapcb1 to mknapcb9).
%   Returns a cell array of ypea.Problem. The optimum is set when the file
%   gives one (not 0).
t = sscanf(fileread(path), "%f");
[~, stem] = fileparts(path);
count = t(1);
pos = 2;
problems = cell(1, count);
for k = 1:count
    n = t(pos);
    m = t(pos + 1);
    opt = t(pos + 2);
    pos = pos + 3;
    if pos + n + m * n + m - 1 > numel(t)
        error("ypea:read", "%s: problem %d is incomplete.", path, k);
    end
    values = t(pos:pos + n - 1)';
    weights = reshape(t(pos + n:pos + n + m * n - 1), n, m)';  % the file lists the weights row by row
    capacity = t(pos + n + m * n:pos + n + m * n + m - 1)';
    pos = pos + n + m * n + m;
    name = string(stem) + "_" + k;
    optimum = [];
    if opt ~= 0
        optimum = opt;
    end
    problems{k} = ypea.problems.knapsack(values, weights, capacity, name=name, optimum=optimum, ...
        source="OR-Library " + name);
end
end
