function [out, seen] = new_configs(make, sp, fixed, budget_settings, rng, n, seen, parents, j, n_iter, d)
% Up to n new settings with their sampling models (sigma and category probabilities).
% out is a cell of {setting, model} pairs. Settings that the algorithm rejects are drawn
% again, and duplicates (keys in seen, a containers.Map) are skipped. parents is a cell
% of {setting, model} pairs, the elites, best first.
if nargin < 8
    parents = {};
end
out = {};
invalid = 0;
tries = 0;
names = fieldnames(sp.params);
if ~isempty(parents)
    k = numel(parents);
    w = (k:-1:1) / (k * (k + 1) / 2);  % rank r of k elites gets (k - r + 1) / (k (k + 1) / 2)
    shrink = (1 / n) ^ (1 / d);
    keep = min((j - 1) / n_iter, 0.9);  % irace's update, capped so no category becomes certain
end
while numel(out) < n && tries < 100 * n
    tries = tries + 1;
    if ~isempty(parents)
        pick = parents{rng.choice(numel(parents), [1 1], w)};
        parent = pick{1};
        model = pick{2};
        sigma = model.sigma * shrink;
        probs = struct();
        cats = fieldnames(model.probs);
        for c = 1:numel(cats)
            values = sp.params.(cats{c}).values;
            same = cellfun(@(v) isequal(v, parent.(cats{c})), values);
            probs.(cats{c}) = (1 - keep) * model.probs.(cats{c}) + keep * double(same);
        end
        cfg = sp.neighbor(rng, parent, sigma, probs);
    else
        sigma = 0.5;
        probs = struct();
        for c = 1:numel(names)
            p = sp.params.(names{c});
            if p.kind == "cat"
                probs.(names{c}) = ones(1, numel(p.values)) / numel(p.values);
            end
        end
        cfg = sp.sample(rng);
    end
    key = jsonencode(orderfields(cfg));
    if isKey(seen, key)
        continue
    end
    try
        args = settings_args(fixed, cfg, budget_settings);
        make(args{:});
    catch e
        if startsWith(string(e.identifier), "ypea:")
            invalid = invalid + 1;
            continue
        end
        rethrow(e)
    end
    seen(key) = true;
    out{end + 1} = {cfg, struct("sigma", sigma, "probs", probs)}; %#ok<AGROW>
end
if isempty(out) && invalid > 0
    error("ypea:settings", "%d sampled settings of %s were all invalid, check the space and the fixed settings", ...
        invalid, func2str(make));
end
end
