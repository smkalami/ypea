function p = categorical(varargin)
%CATEGORICAL A tunable setting with a fixed list of choices.
%   p = ypea.tuning.categorical("rand", "best") or ypea.tuning.categorical(true, false)
values = varargin;
for k = 1:numel(values)
    if ischar(values{k})
        values{k} = string(values{k});
    end
end
p = ypea.tuning.Param("cat", [], [], false, values, [-Inf, Inf]);
end
