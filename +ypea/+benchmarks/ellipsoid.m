function f = ellipsoid(x)
%ELLIPSOID High conditioned elliptic: sum 10^(6 (i-1)/(d-1)) x_i^2. CEC 2017 technical report.
%   x has one point per row (n x d). f is n x 1.
d = size(x, 2);
if d > 1
    w = 10 .^ (6 * (0:d - 1) / (d - 1));
else
    w = 1;
end
f = sum(w .* x.^2, 2);
end
