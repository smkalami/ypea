function [value, label] = a12(a, b, smaller_is_better)
%A12 Effect size of Vargha and Delaney (2000) of two samples of runs.
%   [value, label] = ypea.experiment.stats.a12(a, b, smaller_is_better=true)
%   value is the chance that a random run of a is better than a random run of
%   b, with ties counting half: 0.5 means no difference, 1 that every run of
%   a beats every run of b. label follows their thresholds for the distance
%   from 0.5: "negligible" (value between 0.44 and 0.56), "small", "medium"
%   (from 0.64 or 0.36) and "large" (from 0.71 or 0.29). Infinite values
%   (runs with no feasible solution) are allowed and tie with each other.
%
%   Vargha, A. and Delaney, H. D. (2000). A critique and improvement of the
%   CL common language effect size statistics of McGraw and Wong. Journal of
%   Educational and Behavioral Statistics, 25(2), 101 to 132.
if nargin < 3 || isempty(smaller_is_better)
    smaller_is_better = true;
end
a = double(a(:));
b = double(b(:));
n = numel(a);
m = numel(b);
if n == 0 || m == 0
    error("ypea:settings", "a12 needs at least one value in each sample");
end
r = ypea.experiment.stats.rankdata([a; b]);
larger = (sum(r(1:n)) - n * (n + 1) / 2) / (n * m);  % chance that a run of a is larger
if smaller_is_better
    value = 1 - larger;
else
    value = larger;
end
d = round(abs(value - 0.5), 12);  % 0.56 - 0.5 is not exactly 0.06 in floating point
if d < 0.06
    label = "negligible";
elseif d < 0.14
    label = "small";
elseif d < 0.21
    label = "medium";
else
    label = "large";
end
end
