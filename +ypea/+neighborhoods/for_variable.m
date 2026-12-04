function nb = for_variable(var, kinds, varargin)
%FOR_VARIABLE The neighborhood of a variable, with the given move kinds (default: all of them).
%   nb = ypea.neighborhoods.for_variable(var, kinds, step=0.1, inversion_attribute="edges")
%   See ypea.neighborhoods.Neighborhood for the kinds of each type.
if nargin < 2
    kinds = [];
end
o = ypea.internal.parse_args(varargin, string.empty, ...
    struct("step", 0.1, "inversion_attribute", "edges"), "ypea.neighborhoods.for_variable");
if isa(var, "ypea.Permutation")
    nb = ypea.neighborhoods.PermutationNeighborhood(var, kinds, o.inversion_attribute);
elseif isa(var, "ypea.Integer")
    nb = ypea.neighborhoods.IntegerNeighborhood(var, kinds);
elseif isa(var, "ypea.Real")
    nb = ypea.neighborhoods.RealNeighborhood(var, kinds, o.step);
elseif isa(var, "ypea.Selection")
    nb = ypea.neighborhoods.SelectionNeighborhood(var, kinds);
elseif isa(var, "ypea.BinarySelection")
    nb = ypea.neighborhoods.BinarySelectionNeighborhood(var, kinds);
elseif isa(var, "ypea.Partition")
    nb = ypea.neighborhoods.PartitionNeighborhood(var, kinds);
elseif isa(var, "ypea.FixedSum")
    nb = ypea.neighborhoods.FixedSumNeighborhood(var, kinds);
else
    error("ypea:moves", "%s: no neighborhood for %s.", var.name, class(var));
end
end
