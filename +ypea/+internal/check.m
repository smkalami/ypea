function check(condition, message)
%CHECK Raise an error with message unless condition is true.
if ~condition
    error("ypea:settings", "%s", message);
end
end
