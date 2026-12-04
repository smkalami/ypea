function make = as_handle(algorithm)
% the algorithm class as a function handle (@ypea.DE), from a handle or a class name
if isa(algorithm, "function_handle")
    make = algorithm;
elseif ischar(algorithm) || (isstring(algorithm) && isscalar(algorithm))
    make = str2func(char(algorithm));
else
    error("ypea:settings", "give the algorithm class as a function handle, for example @ypea.DE");
end
end
