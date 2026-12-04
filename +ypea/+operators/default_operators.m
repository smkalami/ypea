function ops = default_operators(var, varargin)
%DEFAULT_OPERATORS The native operators of a variable, or [] if its class has none.
%   ops = ypea.operators.default_operators(var, alpha=0.1, rate=0.1, sigma=0.1)
%   FixedSum has no native operators.
switch class(var)
    case "ypea.Real"
        ops = ypea.operators.RealOperators(var, varargin{:});
    case {"ypea.Integer", "ypea.Binary"}
        ops = ypea.operators.IntegerOperators(var, varargin{:});
    case "ypea.Permutation"
        ops = ypea.operators.PermutationOperators(var, varargin{:});
    case "ypea.Selection"
        ops = ypea.operators.SelectionOperators(var, varargin{:});
    case "ypea.BinarySelection"
        ops = ypea.operators.BinarySelectionOperators(var, varargin{:});
    case {"ypea.Partition", "ypea.BinaryPartition"}
        ops = ypea.operators.PartitionOperators(var, varargin{:});
    otherwise
        ops = [];
end
end
