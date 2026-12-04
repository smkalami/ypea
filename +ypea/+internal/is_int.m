function tf = is_int(x, low)
%IS_INT True for a real integer number (not logical), at least low when given.
tf = isnumeric(x) && isscalar(x) && isreal(x) && isfinite(x) && x == round(x);
if tf && nargin >= 2 && ~isempty(low)
    tf = x >= low;
end
end
