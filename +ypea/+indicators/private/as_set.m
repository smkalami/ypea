function a = as_set(a, name, m)
% an n x m matrix of objective vectors (a row vector is one point, [] is no point)
a = double(a);
if isempty(a)
    if nargin < 3
        m = 0;
    end
    a = zeros(0, m);
    return
end
if ~ismatrix(a) || (nargin >= 3 && size(a, 2) ~= m)
    if nargin < 3
        want = "m";
    else
        want = string(m);
    end
    error("ypea:indicator", "%s must have shape (n, %s), got %s.", name, want, mat2str(size(a)));
end
end
