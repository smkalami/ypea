function problems = classic(dim, varargin)
%CLASSIC A list of classic benchmark problems (all of them by default).
%   problems = ypea.benchmarks.classic(dim, names=[], shift=false, rotate=false, seed=0)
%
%   Returns a cell array of ypea.Problem. With shift or rotate and no
%   names, functions that cannot be transformed (Michalewicz) are left out.
defaults = struct("names", [], "shift", false, "rotate", false, "seed", 0);
o = ypea.internal.parse_args(varargin, string.empty, defaults, "ypea.benchmarks.classic");
list = string(o.names);
if isempty(o.names)
    reg = ypea.benchmarks.registry();
    keep = [reg.transformable] | ~(o.shift || o.rotate);
    list = [reg(keep).name];
end
problems = cell(1, numel(list));
for k = 1:numel(list)
    problems{k} = ypea.benchmarks.problem(list(k), dim, shift=o.shift, rotate=o.rotate, seed=o.seed);
end
end
