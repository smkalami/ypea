function out = front_indicators(ind, obj_values, violations)
% IGD ([] without a true front) and hypervolume of a set of objective values. Only feasible
% rows with finite values count.
m = numel(ind.ideal);
F = ind.sign .* reshape(double(obj_values), [], m);
F = F(violations(:) <= 0 & all(isfinite(F), 2), :);
igd = [];
if ~isempty(ind.front)
    igd = ypea.indicators.igd(F, ind.front);
end
hv = ypea.indicators.hypervolume((F - ind.ideal) ./ ind.scale, (ind.ref_point - ind.ideal) ./ ind.scale);
out = struct("igd", igd, "hypervolume", hv);
end
