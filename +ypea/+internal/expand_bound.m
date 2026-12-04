function b = expand_bound(b, shape, name)
%EXPAND_BOUND A bound as a row of numel(shape) values, in MATLAB's column order.
%   b is a scalar, an array of the given shape, or a vector with as many
%   values as a vector shape.

b = double(b);
if isscalar(b)
    b = repmat(b, 1, prod(shape));
elseif isequal(size(b), shape) || (isvector(b) && shape(1) == 1 && numel(b) == shape(2))
    b = b(:)';
else
    error("ypea:variable", "%s: a bound of size %s does not fit the shape %s.", ...
        name, mat2str(size(b)), mat2str(shape));
end
end
