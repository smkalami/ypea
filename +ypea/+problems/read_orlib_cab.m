function [flows, costs] = read_orlib_cab(path)
%READ_ORLIB_CAB Read the OR-Library CAB file (phub4).
%   [flows, costs] = ypea.problems.read_orlib_cab(path), both 25 x 25.
%   The file lists "i j W(i, j) C(i, j)" for every pair, after the line
%   starting with "param".
lines = splitlines(string(fileread(path)));
start = find(startsWith(strtrim(lines), "param"), 1);
if isempty(start)
    error("ypea:read", "%s: no line starts with ""param"".", path);
end
data = zeros(0, 4);
for k = start + 1:numel(lines)
    values = sscanf(replace(lines(k), ";", " "), "%f")';
    if numel(values) >= 4
        data(end + 1, :) = values(1:4); %#ok<AGROW>
    end
end
n = max(data(:, 1));
flows = zeros(n);
costs = zeros(n);
idx = sub2ind([n n], data(:, 1), data(:, 2));
flows(idx) = data(:, 3);
costs(idx) = data(:, 4);
end
