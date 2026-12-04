function sp = as_space(make, given)
% given as a Space: empty gives the built-in one, a struct of Params is wrapped
if isempty(given)
    sp = ypea.tuning.Space(make);
elseif isa(given, "ypea.tuning.Space")
    sp = given;
elseif isstruct(given)
    sp = ypea.tuning.Space(given);
else
    error("ypea:settings", "space must be a ypea.tuning.Space, a struct of name to ypea.tuning.Param, or empty");
end
end
