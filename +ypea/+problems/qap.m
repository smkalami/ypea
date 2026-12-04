function p = qap(flow, distance, varargin)
%QAP A quadratic assignment problem from a flow matrix and a distance matrix.
%   p = ypea.problems.qap(flow, distance, name="qap", optimum=[], source="")
%
%   Facility i goes to location p(i). The cost is the sum over i and j of
%   flow(i, j) * distance(p(i), p(j)), as in QAPLIB. Both matrices are
%   n x n. The variable is ypea.Permutation("p", n), the data is in p.info
%   (flow, distance), and the problem is vectorized.
o = ypea.internal.parse_args(varargin, string.empty, ...
    struct("name", "qap", "optimum", [], "source", ""), "ypea.problems.qap");
A = double(flow);
B = double(distance);
n = size(A, 1);
if ~isequal(size(A), [n n]) || ~isequal(size(B), [n n])
    error("ypea:problem", "flow and distance must be square matrices of the same size, got %s and %s.", ...
        mat2str(size(A)), mat2str(size(B)));
end
info = struct("source", string(o.source), "best_known", o.optimum, "flow", A, "distance", B);
p = ypea.Problem(vars=ypea.Permutation("p", n), objective=@qap_cost, sense="min", vectorized=true, ...
    outputs=1, name=o.name, optimum=o.optimum, info=info);

    function f = qap_cost(sol)
        % sol.p has one assignment per row
        P = sol.p;
        f = zeros(size(P, 1), 1);
        for r = 1:size(P, 1)
            D = B(P(r, :), P(r, :));
            f(r) = sum(A(:) .* D(:));
        end
    end
end
