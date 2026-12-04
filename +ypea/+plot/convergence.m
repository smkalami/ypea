function ax = convergence(varargin)
%CONVERGENCE Best objective value against evaluations or iterations.
%   ax = ypea.plot.convergence(result1, result2, ..., x="nfe", log=[], ax=[], labels=[], error=false)
%
%   Draws one line per ypea.Result: the best value against the number of
%   evaluations (x="nfe", a step line, since the best value holds from the
%   evaluation that found it onward) or against the iteration (x="iter").
%   error=true draws the distance to the known optimum. log defaults to true
%   when all values are positive. labels names the lines (default: the
%   algorithm names). Returns the axes.
k = 1;
results = {};
while k <= nargin && isa(varargin{k}, "ypea.Result")
    results{end + 1} = varargin{k}; %#ok<AGROW>
    k = k + 1;
end
o = ypea.internal.parse_args(varargin(k:end), string.empty, ...
    struct("x", "nfe", "log", [], "ax", [], "labels", [], "error", false), "ypea.plot.convergence");
x = string(o.x);
if ~any(x == ["nfe", "iter", "iteration"])
    error("ypea:settings", "x must be ""nfe"" or ""iter""");
end
ax = o.ax;
if isempty(ax)
    f = figure();
    f.Units = "inches";
    f.Position(3:4) = [6, 4];
    ax = axes(f);
end
hold(ax, "on");
all_y = [];
for k = 1:numel(results)
    r = results{k};
    if isempty(r.best)
        error("ypea:settings", "a multi-objective result has no best value to draw: plot its front instead");
    end
    h = r.history;
    if x == "nfe"
        xs = [h.trace_nfe(:); r.nfe];
        ys = [h.trace_obj_value(:); h.trace_obj_value(end)];
    else
        xs = h.iteration(:);
        ys = h.best_obj_value(:);
    end
    if o.error
        if isempty(r.optimum)
            error("ypea:settings", "error=true needs a problem with a known optimum");
        end
        ys = abs(ys - r.optimum);
    end
    if isempty(o.labels)
        label = string(r.algorithm);
    else
        label = string(o.labels(k));
    end
    if x == "nfe"
        stairs(ax, xs, ys, "DisplayName", label);
    else
        plot(ax, xs, ys, "DisplayName", label);
    end
    all_y = [all_y; ys]; %#ok<AGROW>
end
hold(ax, "off");
use_log = o.log;
if isempty(use_log)
    use_log = all(all_y(isfinite(all_y)) > 0);
end
if use_log
    set(ax, "YScale", "log");
end
xlabel(ax, ifelse(x == "nfe", "Function evaluations", "Iteration"));
ylabel(ax, ifelse(o.error, "Error", "Best objective value"));
if numel(results) > 1 || ~isempty(o.labels)
    legend(ax, "Interpreter", "none");
end
grid(ax, "on");
ax.GridAlpha = 0.3;
end

function v = ifelse(cond, a, b)
if cond
    v = a;
else
    v = b;
end
end
