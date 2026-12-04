function y = insertion(x, i, j, ~)
%INSERTION Move the item at position i of a row to position j.
%   y = ypea.operators.insertion(x, i, j, rng)
rest = x([1:i - 1, i + 1:end]);
y = [rest(1:j - 1), x(i), rest(j:end)];
end
