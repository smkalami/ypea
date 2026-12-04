function d = tsplib_distances(coords, kind)
%TSPLIB_DISTANCES TSPLIB distance matrix of coords for the edge weight type kind.
%   d = ypea.problems.tsplib_distances(coords, kind), coords one node per row.
%   Supports EUC_2D, EUC_3D, MAN_2D, MAN_3D, MAX_2D, MAX_3D, CEIL_2D, ATT
%   and GEO, with the rounding rules of the TSPLIB documentation (nint(x)
%   is floor(x + 0.5)).
c = double(coords);
kind = upper(string(kind));
n = size(c, 1);
diff = reshape(c, n, 1, []) - reshape(c, 1, n, []);
if any(kind == ["EUC_2D", "EUC_3D"])
    d = floor(sqrt(sum(diff.^2, 3)) + 0.5);
elseif any(kind == ["MAN_2D", "MAN_3D"])
    d = floor(sum(abs(diff), 3) + 0.5);
elseif any(kind == ["MAX_2D", "MAX_3D"])
    d = floor(max(abs(diff), [], 3) + 0.5);
elseif kind == "CEIL_2D"
    d = ceil(sqrt(sum(diff.^2, 3)));
elseif kind == "ATT"
    r = sqrt(sum(diff.^2, 3) / 10);
    t = floor(r + 0.5);
    d = t + (t < r);
elseif kind == "GEO"
    deg = fix(c);
    rad = 3.141592 * (deg + 5.0 * (c - deg) / 3.0) / 180.0;
    lat = rad(:, 1);
    lon = rad(:, 2);
    q1 = cos(lon - lon');
    q2 = cos(lat - lat');
    q3 = cos(lat + lat');
    arg = min(max(0.5 * ((1.0 + q1) .* q2 - (1.0 - q1) .* q3), -1), 1);
    d = fix(6378.388 * acos(arg) + 1.0);
    d(1:n + 1:end) = 0;
else
    error("ypea:read", "Unsupported TSPLIB edge weight type ""%s"".", kind);
end
end
