function f = michalewicz(x, m)
%MICHALEWICZ -sum sin(x_i) sin(i x_i^2 / pi)^(2m), with m = 10. Jamil and Yang (2013).
%   The literature gives the minimum only for some dimensions (about
%   -1.8013 for d = 2, -4.687658 for d = 5 and -9.66015 for d = 10).
%   ypea.benchmarks.michalewicz_optimum(d) computes the minimizer for any d.
if nargin < 2
    m = 10;
end
i = 1:size(x, 2);
f = -sum(sin(x) .* sin(i .* x.^2 / pi).^(2 * m), 2);
end
