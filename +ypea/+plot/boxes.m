function ax = boxes(samples, varargin)
%BOXES Box plots of final values, one box per label.
%   ax = ypea.plot.boxes(samples, log=[], ax=[], ylabel="Final error", title="")
%
%   samples is a cell of label, value pairs, {"DE", v1, "PSO", v2}, or a
%   struct with one field per label, each holding the values of its runs.
%   log defaults to true when the values are positive and span more than a
%   factor of 10. Returns the axes.
o = ypea.internal.parse_args(varargin, string.empty, ...
    struct("log", [], "ax", [], "ylabel", "Final error", "title", ""), "ypea.plot.boxes");
[labels, values] = labeled(samples);
all_v = [];
for k = 1:numel(values)
    all_v = [all_v; double(values{k}(:))]; %#ok<AGROW>
end
finite = all_v(isfinite(all_v));
pos = finite(finite > 0);
use_log = o.log;
if isempty(use_log)
    use_log = ~isempty(pos) && max(pos) / min(pos) > 10;
end
floor_ = [];
if use_log && ~isempty(pos)
    % values of 0 (an exact optimum) are drawn at the bottom edge, as Python clips them
    floor_ = min(pos) / 10;
end
ax = paper_axes(o.ax);
hold(ax, "on");
for k = 1:numel(values)
    v = double(values{k}(:));
    if ~isempty(floor_)
        v(v <= 0) = floor_;
    end
    boxchart(ax, k * ones(size(v)), v, "BoxWidth", 0.6, "MarkerSize", 3, "BoxFaceColor", [0.3 0.3 0.3]);
end
hold(ax, "off");
ax.XLim = [0.5, numel(values) + 0.5];
ax.XTick = 1:numel(values);
ax.XTickLabel = labels;
ax.TickLabelInterpreter = "none";
if numel(values) > 4
    xtickangle(ax, 30);
end
if strlength(string(o.title)) > 0
    title(ax, o.title, "FontSize", 8, "Interpreter", "none");
end
finish(ax, "", o.ylabel, all_v, use_log, false);
end
