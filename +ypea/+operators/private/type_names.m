function names = type_names(types)
% Variable class names as a string row. "Integer" means "ypea.Integer".
names = reshape(string(types), 1, []);
short = ~contains(names, ".");
names(short) = "ypea." + names(short);
end
