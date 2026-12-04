function d = explicit_matrix(values, n, fmt)
% A TSPLIB EXPLICIT distance matrix from the numbers of its EDGE_WEIGHT_SECTION.
fmt = upper(string(fmt));
% for a symmetric matrix, each column format reads like the mirrored row format
column_formats = ["UPPER_COL", "LOWER_COL", "UPPER_DIAG_COL", "LOWER_DIAG_COL"];
row_formats = ["LOWER_ROW", "UPPER_ROW", "LOWER_DIAG_ROW", "UPPER_DIAG_ROW"];
if any(fmt == column_formats)
    fmt = row_formats(fmt == column_formats);
end
values = double(values(:)');
if fmt == "FULL_MATRIX"
    d = reshape(values(1:n * n), n, n)';  % the file lists the matrix row by row
    return
end
if ~any(fmt == ["UPPER_ROW", "LOWER_ROW", "UPPER_DIAG_ROW", "LOWER_DIAG_ROW"])
    error("ypea:read", "Unsupported TSPLIB edge weight format ""%s"".", fmt);
end
upper_part = startsWith(fmt, "UPPER");
diag = contains(fmt, "DIAG");
% the (row, column) pairs in the file's order: row by row
rows = zeros(1, 0);
cols = zeros(1, 0);
for i = 1:n
    if upper_part && diag
        js = i:n;
    elseif upper_part
        js = i + 1:n;
    elseif diag
        js = 1:i;
    else
        js = 1:i - 1;
    end
    rows = [rows, repmat(i, 1, numel(js))]; %#ok<AGROW>
    cols = [cols, js]; %#ok<AGROW>
end
if numel(values) < numel(rows)
    error("ypea:read", "EDGE_WEIGHT_SECTION has %d numbers, %s needs %d.", numel(values), fmt, numel(rows));
end
d = zeros(n);
d(sub2ind([n n], rows, cols)) = values(1:numel(rows));
d(sub2ind([n n], cols, rows)) = values(1:numel(rows));
end
