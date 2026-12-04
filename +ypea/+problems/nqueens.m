function p = nqueens(n)
%NQUEENS The n-Queens problem.
%   p = ypea.problems.nqueens(n=8)
%
%   The queen of row i stands in column q(i), with the variable
%   ypea.Permutation("q", n). A permutation already keeps rows and columns
%   distinct, so the objective counts the pairs of queens that share a
%   diagonal. The optimum is 0 for every n except 2 and 3, where it is 1.
%   The problem is vectorized.
if nargin < 1
    n = 8;
end
n = double(n);
optimum = 0;
if n == 2 || n == 3
    optimum = 1;
end
p = ypea.Problem(vars=ypea.Permutation("q", n), objective=@diagonal_attacks, sense="min", vectorized=true, ...
    outputs=1, name=sprintf("queens%d", n), optimum=optimum, info=struct("source", "classic", "best_known", optimum));
end

function f = diagonal_attacks(sol)
% sol.q has one placement per row
Q = sol.q;
n = size(Q, 2);
f = zeros(size(Q, 1), 1);
for i = 1:n - 1
    for j = i + 1:n
        f = f + (abs(Q(:, i) - Q(:, j)) == j - i);
    end
end
end
