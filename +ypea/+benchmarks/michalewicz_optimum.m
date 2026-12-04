function x = michalewicz_optimum(d)
%MICHALEWICZ_OPTIMUM Minimizer of the Michalewicz function (m = 10) in [0, pi]^d.
%   The function is a sum of one-variable terms, so each coordinate is
%   found on its own: a fine grid, then golden section search.
x = zeros(1, d);
for i = 1:d
    x(i) = coordinate(i);
end
end

function t_best = coordinate(i)
term = @(t) -sin(t) .* sin(i * t.^2 / pi).^20;
t = linspace(0, pi, 200001);
[~, k] = min(term(t));
a = t(max(k - 1, 1));
b = t(min(k + 1, numel(t)));
r = (sqrt(5) - 1) / 2;
for count = 1:80
    c = b - r * (b - a);
    e = a + r * (b - a);
    if term(c) < term(e)
        b = e;
    else
        a = c;
    end
end
t_best = (a + b) / 2;
end
