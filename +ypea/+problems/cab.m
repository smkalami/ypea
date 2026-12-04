function problem = cab(varargin)
%CAB CAB p-hub median instance (O'Kelly 1987), bundled from OR-Library.
%   problem = ypea.problems.cab(n=25, p=2, alpha=0.2, normalize=true)
%
%   n is 10, 15, 20 or 25: the subsets are the first n cities. p is the
%   number of hubs. With normalize (the default, as in most papers), the
%   flows are divided by their total, so the objective is the mean cost per
%   unit of flow. Collection and distribution factors are 1. See
%   ypea.problems.hub_location for the variables, and
%   data/NOTICE-allocation.md for the source and license.
%
%   Reference: M. E. O'Kelly, "A quadratic integer program for the location
%   of interacting hub facilities", European Journal of Operational
%   Research 32 (1987) 393 to 404.
o = ypea.internal.parse_args(varargin, ["n", "p", "alpha"], ...
    struct("n", 25, "p", 2, "alpha", 0.2, "normalize", true), "ypea.problems.cab");
n = o.n;
if ~any(n == [10 15 20 25])
    error("ypea:problem", "n must be 10, 15, 20 or 25.");
end
folder = fileparts(mfilename("fullpath"));
[flows, costs] = ypea.problems.read_orlib_cab(fullfile(folder, "data", "hub_orlib_phub4.txt"));
flows = flows(1:n, 1:n);
costs = costs(1:n, 1:n);
if o.normalize
    flows = flows / sum(flows(:));
end
problem = ypea.problems.hub_location(flows, costs, o.p, o.alpha, name=sprintf("cab%d_p%d_a%g", n, o.p, o.alpha), ...
    source="OR-Library phub4 (CAB)");
end
