function check_fn(fn, n, form)
% Fail early, with a clear message, when fn cannot take n inputs.
if ~isa(fn, "function_handle")
    error("ypea:settings", "fn must be a function handle called as %s.", form);
end
k = nargin(fn);
if k >= 0 && k ~= n
    error("ypea:settings", "%s cannot be called as %s. The row operators (pmx, swap and the like) " + ...
        "go in PermutationOperators(var, crossovers=..., mutations=...).", func2str(fn), form);
end
end
