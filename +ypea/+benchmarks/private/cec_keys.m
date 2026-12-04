function keys = cec_keys(f, dim, spec)
%CEC_KEYS Names of the data arrays function f needs at dimension dim: the shift,
%   the rotation and, for hybrid parts, the shuffle.
keys = {sprintf("shift_data_%d", f), sprintf("M_%d_D%d", f, dim)};
shuffled = spec.kind == "hybrid";
if spec.kind == "composition"
    for i = 1:numel(spec.parts)
        shuffled = shuffled || spec.parts{i}{1}.kind == "hybrid";
    end
end
if shuffled
    keys{end + 1} = sprintf("shuffle_data_%d_D%d", f, dim);
end
keys = cellfun(@char, keys, "UniformOutput", false);
end
