function check_count(value, low, what, name)
%CHECK_COUNT Raise an error unless value is an integer of at least low.
if ~(isnumeric(value) && isscalar(value) && isreal(value) && value == round(value) && value >= low)
    error("ypea:variable", "%s: %s must be an integer of at least %d.", string(name), what, low);
end
end
