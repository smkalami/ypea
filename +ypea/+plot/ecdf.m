function ax = ecdf(evals, max_nfe, varargin)
%ECDF Fixed-target curves: the share of runs that reached a target against the evaluations.
%   ax = ypea.plot.ecdf(evals, max_nfe, ax=[], xlabel="Function evaluations",
%                       ylabel="Share of runs that reached the target", title="")
%
%   evals is a cell of label, value pairs, {"DE", e1, "PSO", e2}, or a struct
%   with one field per label. Each value holds the evaluations each run needed
%   to reach the target (Inf for a run that never did). The curves are steps
%   up to max_nfe. Returns the axes.
o = ypea.internal.parse_args(varargin, string.empty, struct("ax", [], "xlabel", "Function evaluations", ...
    "ylabel", "Share of runs that reached the target", "title", ""), "ypea.plot.ecdf");
[labels, values] = labeled(evals);
ax = paper_axes(o.ax);
hold(ax, "on");
for k = 1:numel(labels)
    v = double(values{k}(:)');
    x = sort(v(isfinite(v)));
    y = [0, 1:numel(x), numel(x)] / max(1, numel(v));
    stairs(ax, [0, x, max_nfe], y, "LineWidth", 1, "DisplayName", labels(k));
end
hold(ax, "off");
ax.YLim = [-0.02, 1.02];
if strlength(string(o.title)) > 0
    title(ax, o.title, "FontSize", 8, "Interpreter", "none");
end
finish(ax, o.xlabel, o.ylabel, 1, false, numel(labels) > 1);
end
