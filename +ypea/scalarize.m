function q = scalarize(problem, weights, varargin)
%SCALARIZE A single-objective problem from a multi-objective one, to minimize.
%   q = ypea.scalarize(problem, weights, method="weighted_sum", ideal=[])
%
%   weights   One nonnegative weight per objective, not all zero.
%   method    "weighted_sum" minimizes sum(w_i * s_i * f_i), with s_i = 1 for an
%             objective to minimize and -1 for one to maximize. It finds only
%             points on the convex parts of the front. "tchebycheff" minimizes
%             max(w_i * |f_i - z_i|) (Zhang and Li 2007), which can reach every
%             point of the front.
%   ideal     The ideal point z for "tchebycheff", in the units of the
%             objectives: a value at least as good as the best possible value
%             of each objective. Required for "tchebycheff".
%
%   The new problem has the same variables, constraints and settings. Its
%   objective calls the original one and combines the values, so constraint
%   values pass through. info.scalarized holds the weights, method and ideal.
%
%   Example:
%       single = ypea.scalarize(problem, [0.5 0.5]);
%       result = ypea.PSO(max_nfe=5000).solve(single, seed=1);
% method and ideal may come by position (method is text, so parse_args cannot tell it from a name)
k = 0;
while k < min(numel(varargin), 2)
    v = varargin{k + 1};
    if (isstring(v) || ischar(v)) && any(string(v) == ["method", "ideal"])
        break
    end
    k = k + 1;
end
o = ypea.internal.parse_args(varargin(k + 1:end), string.empty, struct("method", "weighted_sum", "ideal", []), ...
    "ypea.scalarize");
if k >= 1
    o.method = varargin{1};
end
if k >= 2
    o.ideal = varargin{2};
end
if ~isa(problem, "ypea.Problem")
    error("ypea:problem", "problem must be a ypea.Problem.");
end
m = problem.n_obj;
if m < 2
    error("ypea:problem", "The problem has one objective already.");
end
if isempty(problem.objective)
    error("ypea:problem", "The problem has no objective to scalarize.");
end
w = double(weights(:)');
if numel(w) ~= m || ~all(isfinite(w)) || any(w < 0) || ~any(w > 0)
    error("ypea:problem", "weights must be %d nonnegative numbers, not all zero.", m);
end
method = string(o.method);
if ~any(method == ["weighted_sum", "tchebycheff"])
    error("ypea:problem", "method must be ""weighted_sum"" or ""tchebycheff"".");
end
z = [];
if method == "tchebycheff"
    if isempty(o.ideal)
        error("ypea:problem", "tchebycheff needs the ideal point: ideal=[z1, z2, ...].");
    end
    z = double(o.ideal(:)');
    if numel(z) ~= m || ~all(isfinite(z))
        error("ypea:problem", "ideal must be %d finite numbers.", m);
    end
end
outputs = problem.outputs;  % the wrapper is a one-line function, so give its number of outputs when known
if isempty(outputs) && nargout(problem.objective) >= 1
    outputs = min(nargout(problem.objective), 3);
end
known = containers.Map();  % the number of outputs of the original objective, found once
objective = @(sol) scalarized(problem, known, w, method, z, sol);
info = problem.info;
info.scalarized = struct("weights", w, "method", method, "ideal", z);
q = ypea.Problem(vars=problem.vars, objective=objective, sense="min", vectorized=problem.vectorized, ...
    constraints=problem.constraints, penalty=problem.penalty, equality_atol=problem.equality_atol, ...
    equality_rtol=problem.equality_rtol, equality_scale=problem.equality_scale, ...
    constraint_scaling=problem.constraint_scaling, name=problem.name + " (" + method + ")", info=info, ...
    outputs=outputs);
end

function varargout = scalarized(p, known, w, method, z, sol)
if isKey(known, "count")
    [~, outs] = p.call_objective(known("count"), sol);
else
    [count, outs] = p.call_objective([], sol);
    known("count") = count; %#ok<NASGU> (a handle)
end
m = numel(w);
f = double(outs{1});
if p.vectorized
    f = reshape(f, [], m);
else
    f = reshape(f, 1, m);
end
if method == "weighted_sum"
    s = sum(w .* p.comparator.sign .* f, 2);
else
    s = max(w .* abs(f - z), [], 2);
end
varargout = [{s}, outs(2:end)];
end
