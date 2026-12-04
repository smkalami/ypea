function ax = finish(ax, x_label, y_label, values, use_log, show_legend)
% labels, 8 point text, the log scale (when asked, or when the values span more than a factor of 10), grid
font = 8;
values = values(isfinite(values));
pos = values(values > 0);
if isempty(use_log)
    use_log = ~isempty(pos) && max(pos) / min(pos) > 10;
end
if use_log
    set(ax, "YScale", "log");  % values of 0 (an exact optimum) are not drawn on a log scale
end
xlabel(ax, x_label, "FontSize", font);
ylabel(ax, y_label, "FontSize", font);
ax.FontSize = font;
if show_legend
    legend(ax, "FontSize", font - 1, "Box", "off", "Interpreter", "none");
end
grid(ax, "on");
ax.GridAlpha = 0.3;
end
