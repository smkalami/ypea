function p = cec_problem(fn, x_opt, source, excluded)
%CEC_PROBLEM A CEC function as a vectorized ypea.Problem with one variable x in [-100, 100].
info = struct("suite", fn.suite, "func", fn.number, "dim", fn.dim, "x_opt", x_opt, "source", source);
if excluded
    info.excluded = true;
end
call = fn.call;
p = ypea.Problem(vars=ypea.Real("x", shape=fn.dim, lb=-100, ub=100), objective=@objective, vectorized=true, ...
    name=sprintf("%s_f%d_d%d", fn.suite, fn.number, fn.dim), optimum=fn.bias, info=info);

    % a nested function reports nargout = 1, so the problem knows there are no constraints
    function f = objective(sol)
        f = call(sol.x);
    end
end
