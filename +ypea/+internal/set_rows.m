function pop = set_rows(pop, idx, new)
%SET_ROWS The population with rows idx replaced by the rows of new, in order.
pop.X(idx, :) = new.X;
pop.F(idx, :) = new.F;
pop.V(idx) = new.V;
end
