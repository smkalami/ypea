function ax = rank_bars(ranks, varargin)
%RANK_BARS Bar chart of average ranks (lower is better).
%   ax = ypea.plot.rank_bars(ranks, ax=[], ylabel="Average Friedman rank")
%
%   ranks is a cell of label, rank pairs, {"DE", 1.5, "PSO", 2.5}, or a
%   struct with one field per label. Returns the axes.
o = ypea.internal.parse_args(varargin, string.empty, ...
    struct("ax", [], "ylabel", "Average Friedman rank"), "ypea.plot.rank_bars");
[labels, values] = labeled(ranks);
r = cellfun(@double, values);
n = numel(r);
ax = paper_axes(o.ax);
bar(ax, 1:n, r, 0.6, "FaceColor", [0.45 0.45 0.45]);
ax.XTick = 1:n;
ax.XTickLabel = labels;
ax.TickLabelInterpreter = "none";
if n > 4
    xtickangle(ax, 30);
end
ax.YLim = [0, max([n, r]) + 0.2];
finish(ax, "", o.ylabel, [], false, false);
ax.XGrid = "off";
end
