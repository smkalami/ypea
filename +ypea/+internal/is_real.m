function tf = is_real(x, low, high)
%IS_REAL True for a finite real number (not logical), within [low, high] when given.
tf = isnumeric(x) && isscalar(x) && isreal(x) && isfinite(x);
if tf && nargin >= 2 && ~isempty(low)
    tf = x >= low;
end
if tf && nargin >= 3 && ~isempty(high)
    tf = x <= high;
end
end
