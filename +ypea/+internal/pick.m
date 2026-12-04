function choice = pick(w, allowed, r, greedy, rcl)
%PICK One choice per row of w (m x C), for the step by step construction of ypea.internal.Construction.
%   The choice is drawn with probability proportional to the weight among
%   the allowed choices (r: m x 1 uniform numbers in [0, 1)), or is the
%   largest weight where greedy is true (ties broken at random with the
%   same r). Infinite weights share the choice among themselves, and a row
%   whose allowed weights are all zero or not finite chooses uniformly among
%   the allowed choices. With rcl (alpha in [0, 1], GRASP), the choice is
%   uniform among the allowed choices whose weight is at least
%   w_max - alpha (w_max - w_min). Returns 1-based column indices (m x 1).
if nargin < 4
    greedy = [];
end
if nargin < 5
    rcl = [];
end
r = r(:);
w(~allowed) = 0;
if ~all(isfinite(w(:)))
    w(isnan(w) | w == -Inf) = 0;
    inf_ = isinf(w);
    has_inf = any(inf_, 2);
    w = max(w, 0);
    w(has_inf, :) = double(inf_(has_inf, :));
elseif min(w(:)) < 0
    w = max(w, 0);
end
top = max(w, [], 2);
if min(top) > 0
    w = w ./ top;  % no overflow in the sum
else
    pos = top > 0;
    w(pos, :) = w(pos, :) ./ top(pos);
    w(~pos, :) = double(allowed(~pos, :));
end
if ~isempty(rcl)  % the restricted candidate list, all equally likely
    a = w;
    a(~allowed) = -Inf;
    hi = max(a, [], 2);
    a(~allowed) = Inf;
    lo = min(a, [], 2);
    w = double(allowed & (w >= hi - rcl * (hi - lo)));
end
C = size(w, 2);
cs = cumsum(w, 2);
choice = min(sum(cs <= r .* cs(:, end), 2), C - 1) + 1;
m = size(w, 1);
miss = find(w(sub2ind(size(w), (1:m)', choice)) <= 0);  % rounding at the end of the row
for i = miss'
    choice(i) = find(w(i, :) > 0, 1, "last");
end
if ~isempty(greedy) && any(greedy)  % the largest weight, ties broken at random with the same r
    top_ = w >= max(w, [], 2);
    n_top = sum(top_, 2);
    kth = min(floor(r .* n_top), n_top - 1);
    [~, best] = max(cumsum(top_, 2) > kth, [], 2);
    choice(greedy) = best(greedy);
end
end
