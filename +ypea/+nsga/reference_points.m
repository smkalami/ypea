function ref = reference_points(m, divisions)
%REFERENCE_POINTS Structured reference points of NSGA-III on the unit simplex (Das and Dennis 1998).
%   ref = ypea.nsga.reference_points(m, divisions) is H x m. divisions is p,
%   the number of divisions of each objective (nchoosek(m + p - 1, p)
%   points), or a pair [p_boundary, p_inside] for two layers: the inside
%   layer is shrunk by half toward the center of the simplex (Deb and Jain
%   2014, Fig. 4). Empty or omitted gives ypea.nsga.default_divisions(m).
if nargin < 2 || isempty(divisions)
    divisions = ypea.nsga.default_divisions(m);
end
layers = cell(numel(divisions), 1);
for k = 1:numel(divisions)
    q = divisions(k);
    layers{k} = ypea.benchmarks.das_dennis(nchoosek(q + m - 1, m - 1), m);
end
if numel(layers) == 2
    layers{2} = 0.5 * layers{2} + 0.5 / m;
end
ref = vertcat(layers{:});
end
