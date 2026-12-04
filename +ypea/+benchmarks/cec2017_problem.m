function p = cec2017_problem(fnum, dim)
%CEC2017_PROBLEM CEC 2017 function fnum at dimension dim as a vectorized ypea.Problem.
%   p = ypea.benchmarks.cec2017_problem(fnum, dim)
%
%   One Real variable x of size dim in [-100, 100], optimum = 100 * fnum, and
%   info with suite, func (the function number), dim, x_opt (the location of the optimum) and
%   source. F2 also has info excluded = true. See ypea.benchmarks.cec2017.
t = cec_table("cec2017");
data = cec_build("cec2017", fnum, dim);
if fnum == 9
    % the C code's Levy has its minimum where the rotated point is all ones
    x_opt = data.shift + (data.M \ ones(dim, 1)).';
else
    x_opt = data.shift(1, :);
end
p = cec_problem(data, x_opt, t.source, fnum == 2);
end
