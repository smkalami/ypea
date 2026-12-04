function [labels, values] = labeled(items)
% labels (string row) and values (cell row) from a struct (field = label) or a cell of
% label, value pairs, {"A", a, "B", b}, which allows any label text
if isstruct(items)
    labels = string(fieldnames(items))';
    values = struct2cell(items)';
elseif iscell(items) && mod(numel(items), 2) == 0
    labels = string(items(1:2:end));
    values = items(2:2:end);
else
    error("ypea:settings", "give a struct, or a cell of label, value pairs such as {""A"", a, ""B"", b}");
end
end
