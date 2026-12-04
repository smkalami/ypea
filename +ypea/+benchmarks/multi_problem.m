function p = multi_problem(name, varargin)
%MULTI_PROBLEM A ZDT, DTLZ or WFG benchmark as a vectorized ypea.Problem with one variable x.
%   p = ypea.benchmarks.multi_problem(name, m=[], dim=[], front_points=1000)
%
%   name          One of "zdt1" to "zdt6", "dtlz1" to "dtlz7", "wfg1" to "wfg9".
%   m             Number of objectives of DTLZ and WFG (default 3). ZDT always has 2.
%   dim           Number of variables (bits for ZDT5). The default is the usual
%                 size, for example 30 for ZDT1 and m - 1 + 10 for DTLZ2.
%   front_points  Size of the sample of the true Pareto front,
%                 ypea.benchmarks.pareto_front(name, front_points, m).
%
%   The name is <name>_m<m>_d<dim>, for example dtlz2_m3_d12. info holds
%   pareto_front (the sampled true front, n x m), suite and front (the shape
%   of the front). ZDT5 has one Binary variable with dim bits, the others one
%   Real variable with the bounds of ypea.benchmarks.multi_registry.
o = ypea.internal.parse_args(varargin, string.empty, struct("m", [], "dim", [], "front_points", 1000), ...
    "ypea.benchmarks.multi_problem");
key = lower(string(name));
reg = ypea.benchmarks.multi_registry();
b = reg([reg.name] == key);
if isempty(b)
    error("ypea:benchmark", "Unknown multi-objective benchmark ""%s"", choose from %s.", name, ...
        strjoin([reg.name], ", "));
end
m = o.m;
if ~isempty(b.n_obj) && ~isempty(m) && m ~= b.n_obj
    error("ypea:benchmark", "%s has %d objectives.", name, b.n_obj);
end
if ~isempty(b.n_obj)
    m = b.n_obj;
elseif isempty(m)
    m = b.default_m;
end
dim = o.dim;
if isempty(dim)
    dim = b.default_dim(m);
end
if b.binary
    var = ypea.Binary("x", shape=dim);
else
    [lb, ub] = b.bounds(dim);
    var = ypea.Real("x", shape=dim, lb=lb, ub=ub);
end
fn = b.fn;
if b.suite == "ZDT"
    call = @(x) fn(x);
else
    call = @(x) fn(x, m);
end
call(zeros(1, dim));  % raises here for a wrong size
info = struct("pareto_front", ypea.benchmarks.pareto_front(key, o.front_points, m), "suite", b.suite, ...
    "front", b.front);
p = ypea.Problem(vars=var, objective=@objective, vectorized=true, n_obj=m, ...
    name=sprintf("%s_m%d_d%d", key, m, dim), info=info);

    % a nested function reports nargout = 1, so the problem knows there are no constraints
    function f = objective(sol)
        f = call(sol.x);
    end
end
