function p = cec2022_problem(fnum, dim)
%CEC2022_PROBLEM CEC 2022 function fnum at dimension dim as a vectorized ypea.Problem.
%   p = ypea.benchmarks.cec2022_problem(fnum, dim)
%
%   One Real variable x of size dim in [-100, 100], optimum set to the
%   function's optimal value, and info with suite, func (the function number), dim, x_opt (the
%   location of the optimum) and source. See ypea.benchmarks.cec2022.
t = cec_table("cec2022");
data = cec_build("cec2022", fnum, dim);
p = cec_problem(data, data.shift(1, :), t.source, false);
end
