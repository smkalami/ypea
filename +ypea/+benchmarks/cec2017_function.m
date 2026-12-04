function [f, data] = cec2017_function(fnum, dim)
%CEC2017_FUNCTION The function of CEC 2017 function fnum at dimension dim.
%   [f, data] = ypea.benchmarks.cec2017_function(fnum, dim)
%
%   f is a function handle: f(x) takes points x, one per row (n x dim), and
%   returns their values as a column. data holds the official data the
%   function uses: shift (one row, or one row per part of a composition), M
%   (the rotation, dim x dim, or dim x dim x parts), S (the 1-based shuffle,
%   or []), bias (the optimal value) and spec.
%
%   See ypea.benchmarks.cec2017 for the functions defined at each dimension.
data = cec_build("cec2017", fnum, dim);
f = data.call;
end
