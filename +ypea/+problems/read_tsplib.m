function p = read_tsplib(path, optimum)
%READ_TSPLIB Read a TSPLIB file (TSP or ATSP) and return the TSP problem.
%   p = ypea.problems.read_tsplib(path, optimum=[])
%
%   optimum defaults to the TSPLIB value for the known instances in
%   ypea.problems.TSPLIB_OPTIMA. Node coordinates (or display coordinates)
%   are kept in info.coords for plotting. TSPLIB files are not bundled:
%   download them from http://comopt.ifi.uni-heidelberg.de/software/TSPLIB95/
if nargin < 2
    optimum = [];
end
[spec, sections] = parse_tsplib(fileread(path));
n = str2double(spec.DIMENSION);
kind = upper(field_or(spec, "EDGE_WEIGHT_TYPE", "EUC_2D"));
coords = [];
for key = ["NODE_COORD_SECTION", "DISPLAY_DATA_SECTION"]
    if isfield(sections, key)
        table = reshape(sections.(key), [], n)';
        coords = table(:, 2:end);
        break
    end
end
if kind == "EXPLICIT"
    D = explicit_matrix(sections.EDGE_WEIGHT_SECTION, n, field_or(spec, "EDGE_WEIGHT_FORMAT", "FULL_MATRIX"));
else
    table = reshape(sections.NODE_COORD_SECTION, [], n)';
    D = ypea.problems.tsplib_distances(table(:, 2:end), kind);
end
[~, stem] = fileparts(path);
name = string(field_or(spec, "NAME", stem));
for suffix = [".tsp", ".atsp"]
    if endsWith(name, suffix)
        name = extractBefore(name, strlength(name) - strlength(suffix) + 1);
    end
end
optima = ypea.problems.TSPLIB_OPTIMA();
if isempty(optimum) && isKey(optima, name)
    optimum = optima(name);
end
if size(coords, 2) > 2
    coords = coords(:, 1:2);
end
p = ypea.problems.tsp(coords, distances=D, name=name, optimum=optimum, source="TSPLIB " + name);
end
