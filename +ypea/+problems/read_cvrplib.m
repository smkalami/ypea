function p = read_cvrplib(path, varargin)
%READ_CVRPLIB Read a CVRPLIB file (TSPLIB like .vrp format) and return the CVRP problem.
%   p = ypea.problems.read_cvrplib(path, n_vehicles=[], rounding=true, optimum=[])
%
%   Needs NODE_COORD_SECTION (EUC_2D) or an EXPLICIT edge weight section,
%   DEMAND_SECTION and DEPOT_SECTION with one depot. n_vehicles defaults to
%   the -kN part of the name (for example A-n32-k5), else to
%   ceil(total demand / capacity). With rounding (the default, the CVRPLIB
%   convention for EUC_2D), distances are rounded to the nearest integer.
%   optimum defaults to a value given in the COMMENT line ("Optimal value:
%   784"). In some sets the -kN number is the fewest vehicles possible, and
%   the best known solution uses more routes, so pass a larger n_vehicles
%   when the instance needs it. The depot becomes node 1. CVRPLIB files are
%   not bundled: download them from https://galgos.inf.puc-rio.br/cvrplib/
o = ypea.internal.parse_args(varargin, "n_vehicles", struct("n_vehicles", [], "rounding", true, "optimum", []), ...
    "ypea.problems.read_cvrplib");
[spec, sections] = parse_tsplib(fileread(path));
n = str2double(spec.DIMENSION);
kind = upper(field_or(spec, "EDGE_WEIGHT_TYPE", "EUC_2D"));
coords = [];
if isfield(sections, "NODE_COORD_SECTION")
    table = reshape(sections.NODE_COORD_SECTION, [], n)';
    coords = table(:, 2:3);
end
if kind == "EUC_2D"
    if o.rounding
        D = ypea.problems.tsplib_distances(coords, kind);
    else
        D = sqrt((coords(:, 1) - coords(:, 1)').^2 + (coords(:, 2) - coords(:, 2)').^2);
    end
elseif kind == "EXPLICIT"
    D = explicit_matrix(sections.EDGE_WEIGHT_SECTION, n, field_or(spec, "EDGE_WEIGHT_FORMAT", "FULL_MATRIX"));
else
    error("ypea:read", "Unsupported edge weight type ""%s"", expected EUC_2D or EXPLICIT.", kind);
end
table = reshape(sections.DEMAND_SECTION, 2, n)';
demand = table(:, 2)';
depots = field_or(sections, "DEPOT_SECTION", 1);
depots = depots(depots >= 1);
if numel(depots) ~= 1
    error("ypea:read", "Exactly one depot is supported.");
end
order = [depots, setdiff(1:n, depots)];
capacity = str2double(spec.CAPACITY);
[~, stem] = fileparts(path);
name = string(field_or(spec, "NAME", stem));
k = o.n_vehicles;
if isempty(k)
    token = regexp(name, "-k(\d+)", "tokens", "once");
    if isempty(token)
        k = ceil(sum(demand) / capacity);
    else
        k = str2double(token{1});
    end
end
optimum = o.optimum;
if isempty(optimum)
    token = regexp(field_or(spec, "COMMENT", ""), "(?i)optimal value:\s*([\d.]+)", "tokens", "once");
    if ~isempty(token)
        optimum = str2double(token{1});
    end
end
if ~isempty(coords)
    coords = coords(order, :);
end
p = ypea.problems.cvrp(coords, demand(order), capacity, k, distances=D(order, order), name=name, ...
    optimum=optimum, source="CVRPLIB " + name);
end
