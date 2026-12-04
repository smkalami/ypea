function shape = value_shape(shape, lb, ub, name)
%VALUE_SHAPE The size of one value of a numeric variable.
%   An empty shape follows the bounds lb and ub: scalars give [1 1], a
%   vector (either orientation) gives [1 d], a matrix gives its size. A
%   number d gives [1 d], and [r c] gives [r c].

if isempty(shape)
    sizes = {size(lb), size(ub)};
    shape = [1 1];
    for k = 1:2
        s = sizes{k};
        if prod(s) > 1
            if min(s) == 1 && numel(s) == 2
                s = [1, max(s)];
            end
            if prod(shape) > 1 && ~isequal(s, shape)
                error("ypea:variable", "%s: the bounds have different sizes.", name);
            end
            shape = s;
        end
    end
elseif isscalar(shape)
    shape = [1, double(shape)];
else
    shape = double(shape(:)');
end
if numel(shape) ~= 2 || any(shape < 1) || any(shape ~= round(shape))
    error("ypea:variable", "%s: shape must be a positive number d or a size [r c].", name);
end
end
