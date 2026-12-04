function ax = front(varargin)
%FRONT Objective vectors of one or more fronts.
%   ax = ypea.plot.front(F1, F2, ..., true_front=[], labels=[], kind=[], ax=[], objectives=[])
%
%   Each front is an n x m array of objective values, a ypea.Front or a
%   ypea.Result, drawn as given, so maximized objectives are not flipped.
%   Two objectives give a 2D scatter plot and three a 3D scatter plot. More
%   objectives, or kind="parallel", give parallel coordinates: one line per
%   point across the objectives. true_front (for example from
%   ypea.benchmarks.pareto_front) is drawn in gray behind the fronts.
%   objectives names the axes (default f_1, f_2, ...). Returns the axes.
k = 1;
sets = {};
while k <= nargin && ~(ischar(varargin{k}) || (isstring(varargin{k}) && isscalar(varargin{k})))
    f = varargin{k};
    if isa(f, "ypea.Result")
        f = f.front;
    end
    if isa(f, "ypea.Front")
        f = f.obj_values;
    end
    sets{end + 1} = double(f); %#ok<AGROW>
    k = k + 1;
end
o = ypea.internal.parse_args(varargin(k:end), string.empty, struct("true_front", [], "labels", [], ...
    "kind", [], "ax", [], "objectives", []), "ypea.plot.front");
true_front = double(o.true_front);
every = sets;
if ~isempty(true_front)
    every{end + 1} = true_front;
end
if isempty(every)
    error("ypea:settings", "front needs at least one array");
end
m = size(every{1}, 2);
for j = 1:numel(every)
    if ~ismatrix(every{j}) || size(every{j}, 2) ~= m
        error("ypea:settings", "all fronts must have size n x m with the same m");
    end
end
kind = string(o.kind);
if isempty(o.kind)
    kind = "scatter";
    if m > 3
        kind = "parallel";
    end
end
if ~any(kind == ["scatter", "parallel"])
    error("ypea:settings", "kind must be ""scatter"" or ""parallel""");
end
if kind == "scatter" && ~any(m == [2, 3])
    error("ypea:settings", "a scatter plot needs 2 or 3 objectives; use kind=""parallel""");
end
names = "f_{" + (1:m) + "}";
if ~isempty(o.objectives)
    names = string(o.objectives);
end
labels = strings(1, numel(sets));
if ~isempty(o.labels)
    labels = string(o.labels);
elseif numel(sets) > 1
    labels = "Front " + (1:numel(sets));
end
ax = o.ax;
if isempty(ax)
    fig = figure();
    fig.Units = "inches";
    fig.Position(3:4) = [5, 4];
    ax = axes(fig);
end
colors = ax.ColorOrder;
hold(ax, "on");
if kind == "parallel"
    x = 1:m;
    if ~isempty(true_front)
        plot(ax, x, true_front', "Color", [0.75 0.75 0.75], "LineWidth", 0.5, "HandleVisibility", "off");
    end
    for j = 1:numel(sets)
        color = colors(mod(j - 1, size(colors, 1)) + 1, :);
        lines = plot(ax, x, sets{j}', "Color", color, "LineWidth", 0.8, "HandleVisibility", "off");
        if strlength(labels(j)) > 0 && ~isempty(lines)
            lines(1).DisplayName = labels(j);
            lines(1).HandleVisibility = "on";
        end
    end
    ax.XTick = x;
    ax.XTickLabel = names;
    ylabel(ax, "Objective value");
    ax.XGrid = "on";
    ax.GridAlpha = 0.3;
else
    if ~isempty(true_front)
        draw(ax, true_front, m, 2, [0.7 0.7 0.7], "True front");
    end
    for j = 1:numel(sets)
        draw(ax, sets{j}, m, 12, colors(mod(j - 1, size(colors, 1)) + 1, :), labels(j));
    end
    xlabel(ax, names(1));
    ylabel(ax, names(2));
    if m == 3
        zlabel(ax, names(3));
        view(ax, 3);
    else
        grid(ax, "on");
        ax.GridAlpha = 0.3;
    end
end
hold(ax, "off");
if any(strlength(labels) > 0) || (~isempty(true_front) && kind == "scatter")
    legend(ax);
end
end

function draw(ax, f, m, size_, color, label)
% one scatter set, in the legend only when it has a label
visible = "off";
if strlength(label) > 0
    visible = "on";
end
if m == 3
    scatter3(ax, f(:, 1), f(:, 2), f(:, 3), size_, color, "filled", "DisplayName", label, ...
        "HandleVisibility", visible);
else
    scatter(ax, f(:, 1), f(:, 2), size_, color, "filled", "DisplayName", label, "HandleVisibility", visible);
end
end
