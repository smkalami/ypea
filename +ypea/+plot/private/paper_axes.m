function ax = paper_axes(ax)
% the given axes, or the axes of a new figure sized for one column of a paper (3.5 by 2.6 inches)
if ~isempty(ax)
    return
end
f = figure();
f.Units = "inches";
f.Position(3:4) = [3.5, 2.6];
ax = axes(f);
end
