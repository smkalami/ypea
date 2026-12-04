classdef (Abstract) Variable < matlab.mixin.Heterogeneous
    %VARIABLE Base class of the decision variable types.
    %   Every variable is stored as a block of codes in [0, 1]. A variable
    %   knows how many codes it needs (code_size), how to turn codes into
    %   values (decode) and how to turn a value back into codes (encode).
    %
    %   decode is batch first: codes have size n x code_size. A scalar
    %   variable gives n x 1 values, a vector gives n x d, and a matrix of
    %   size r x c gives n x r x c. Partition variables give an n x 1 cell.
    %   value_at(batch, i) returns the value of solution i.

    properties (SetAccess = protected)
        name        % the variable name, a field of each solution
        shape       % size of one value, for example [1 1], [1 d] or [r c]
        code_size   % number of codes
    end

    properties (SetAccess = protected, Hidden)
        array_valued = true  % false when values are cell arrays (Partition)
    end

    methods (Abstract)
        values = decode(obj, codes)
        codes = encode(obj, value)
    end

    methods
        function value = value_at(obj, batch, i)
            %VALUE_AT The value of solution i in a decoded batch.
            if ~obj.array_valued
                value = batch{i};
            elseif obj.shape(1) == 1 && numel(obj.shape) == 2
                value = batch(i, :);
            else
                value = reshape(batch(i, :), obj.shape);
            end
        end

        function values = sample(obj, rng, n)
            %SAMPLE Random values: one value, or a batch of n when n is given.
            %   rng is a ypea.Rng, or empty for a new random stream.
            if nargin < 2 || isempty(rng)
                rng = ypea.Rng([]);
            end
            if nargin < 3 || isempty(n)
                values = obj.value_at(obj.decode(rng.random(1, obj.code_size)), 1);
            else
                values = obj.decode(rng.random(n, obj.code_size));
            end
        end
    end

    methods (Access = protected)
        function obj = init_name(obj, name)
            if ~((ischar(name) || (isstring(name) && isscalar(name))) && isvarname(name))
                error("ypea:variable", "A variable name must be a valid MATLAB name, got ""%s"".", string(name));
            end
            obj.name = string(name);
        end

        function batch = to_batch(obj, flat)
            % flat is n x numel(value), each row in MATLAB's column order
            if obj.shape(1) == 1 && numel(obj.shape) == 2
                batch = flat;
            else
                batch = reshape(flat, [size(flat, 1), obj.shape]);
            end
        end
    end

    methods (Static, Sealed, Access = protected)
        function obj = getDefaultScalarElement()
            obj = ypea.Real("x");
        end
    end
end
