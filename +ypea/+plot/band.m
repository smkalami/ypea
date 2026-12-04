function ax = band(x, curves, varargin)
%BAND Convergence over several runs: a center line and a band of the middle half.
%   ax = ypea.plot.band(x, curves, center="median", log=[], ax=[], xlabel="Function evaluations",
%                       ylabel="Error", title="")
%
%   curves is a cell of label, value pairs, {"DE", Y1, "PSO", Y2}, or a struct
%   with one field per label. Each value has one row per run and one column
%   per entry of x. Draws the median (or the mean, center="mean") of the runs
%   and a band from the 25th to the 75th percentile. log defaults to true
%   when the values are positive and span more than a factor of 10. Returns
%   the axes.
o = ypea.internal.parse_args(varargin, string.empty, struct("center", "median", "log", [], "ax", [], ...
    "xlabel", "Function evaluations", "ylabel", "Error", "title", ""), "ypea.plot.band");
if ~any(string(o.center) == ["median", "mean"])
    error("ypea:settings", "center must be ""median"" or ""mean""");
end
[labels, values] = labeled(curves);
ax = paper_axes(o.ax);
hold(ax, "on");
x = x(:)';
shown = [];
for k = 1:numel(labels)
    y = double(values{k});
    if string(o.center) == "median"
        mid = median(y, 1);
    else
        mid = mean(y, 1);
    end
    lo = percentile(y, 25);
    hi = percentile(y, 75);
    h = plot(ax, x, mid, "LineWidth", 1, "DisplayName", labels(k));
    if size(y, 1) > 1
        fill(ax, [x, fliplr(x)], [lo, fliplr(hi)], h.Color, "FaceAlpha", 0.2, "EdgeColor", "none", ...
            "HandleVisibility", "off");
    end
    shown = [shown, mid, lo, hi]; %#ok<AGROW>
end
hold(ax, "off");
if strlength(string(o.title)) > 0
    title(ax, o.title, "FontSize", 8, "Interpreter", "none");
end
finish(ax, o.xlabel, o.ylabel, shown, o.log, numel(labels) > 1);
end
