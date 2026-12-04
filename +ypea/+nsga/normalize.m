function [fn, ideal, extremes, a] = normalize(f, ideal, extremes, first, feasible)
%NORMALIZE Adaptive normalization of NSGA-III (Deb and Jain 2014, Algorithm 2).
%   [fn, ideal, extremes, intercepts] = ypea.nsga.normalize(f, ideal,
%   extremes, first, feasible). f (n x m) holds the objective values of S_t,
%   all to be minimized. ideal and extremes (m x m) are the ideal point and
%   the extreme points found so far (empty at the start), and first marks
%   the members of the first front. Rows with non-finite values are left
%   out of every step and come back as NaN. All arguments but f may be
%   empty or omitted.
%
%   The ideal point is the smallest value of each objective so far. The
%   extreme point of axis j minimizes ASF(x, w^j) = max_i f'_i(x) / w^j_i
%   over the previous extreme points and S_t, with w^j_i = 1e-6 except
%   w^j_j = 1. The intercepts come from the hyperplane through the extreme
%   points. When it does not exist (singular), or an intercept is not
%   finite or at most 1e-6, each intercept is the largest translated value
%   in the first front, and an intercept still at most 1e-6 is the largest
%   translated value in S_t. Only the rows marked in feasible (all rows when
%   none is marked) set the ideal point and the extreme points, so an
%   infeasible row cannot fix the normalization for the rest of a
%   constrained run. fn = (f - ideal) ./ intercepts.
if nargin < 2
    ideal = [];
end
if nargin < 3
    extremes = [];
end
if nargin < 4
    first = [];
end
if nargin < 5
    feasible = [];
end
f = double(f);
[n, m] = size(f);
fin = all(isfinite(f), 2);
fn = nan(n, m);
a = [];
if ~any(fin)
    return
end
ff = f(fin, :);
use = fin;
if ~isempty(feasible) && any(fin & feasible(:))
    use = fin & feasible(:);
end
fu = f(use, :);
if isempty(ideal)
    ideal = min(fu, [], 1);
else
    ideal = min(ideal, min(fu, [], 1));
end
cand = [extremes; fu];
w = 1e-6 * ones(m);
w(1:m + 1:end) = 1;
best = zeros(m, 1);
for j = 1:m
    asf = max((cand - ideal) ./ w(j, :), [], 2);
    [~, best(j)] = min(asf);
end
extremes = cand(best, :);
a = intercepts(extremes - ideal);
if isempty(a)
    mask = true(size(ff, 1), 1);
    if ~isempty(first) && any(first(fin))
        first = first(:);
        mask = first(fin);
    end
    a = max(ff(mask, :) - ideal, [], 1);
    whole = max(ff - ideal, [], 1);
    small = ~(a > 1e-6);
    a(small) = whole(small);
end
a = max(a, 1e-12);  % an objective with no range at all
fn(fin, :) = (ff - ideal) ./ a;
end

function a = intercepts(e)
% intercepts of the hyperplane through the translated extreme points (rows of e), or []
one = ones(size(e, 1), 1);
s1 = warning("off", "MATLAB:singularMatrix");
s2 = warning("off", "MATLAB:nearlySingularMatrix");
b = e \ one;
warning(s1);
warning(s2);
a = 1 ./ b';
if ~(all(abs(e * b - one) <= 1e-8 + 1e-5) && all(isfinite(a)) && all(a > 1e-6))
    a = [];
end
end
