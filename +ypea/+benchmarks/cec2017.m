function problems = cec2017(dim, varargin)
%CEC2017 CEC 2017 single-objective bound-constrained benchmark problems.
%   problems = ypea.benchmarks.cec2017(dim, functions=[], include_f2=false)
%
%   dim         One of 2, 10, 20, 30, 50 and 100.
%   functions   Function numbers. By default, every function the C code
%               defines at dim except F2. Named functions must exist at dim.
%   include_f2  Add F2 to the default list. F2 was removed from the
%               competition because it is numerically unstable.
%
%   Returns a cell array of ypea.Problem, each with optimum = 100 * f and
%   info with suite, func (the function number), dim, x_opt and source.
%
%   A port of the official C code cec17_test_func.cpp (Awad, Ali, Suganthan,
%   Liang and Qu, 2016), with the official shift vectors, rotation matrices
%   and shuffle data (see NOTICE.md in the private folder of this package).
%   The search range is [-100, 100] in every dimension.
%
%   Functions at each dimension, as in the C code:
%       2                    F1 to F10 and F23 to F28
%       10, 30, 50, 100      F1 to F30
%       20                   F1 to F10 and F20 to F28
%
%   The C code differs from the technical report in a few places, and the
%   port follows the C code:
%   - F6 (Schaffer F7) uses the shifted point without the rotation.
%   - F8 (non continuous Rastrigin) is the plain shifted and rotated
%     Rastrigin function.
%   - F9 (Levy) has its minimum where the rotated point is all ones, at
%     o + inv(M) * ones instead of at the shift vector o.
%   - In F14 and F20, the Schaffer F7 part reads the first variables of the
%     whole shuffled vector instead of its own segment.
%
%   Location of the optimum (info x_opt): the shift vector for F1 to F20
%   except F9, and the first shift vector of the compositions F21 to F30.
o = ypea.internal.parse_args(varargin, "functions", struct("functions", [], "include_f2", false), ...
    "ypea.benchmarks.cec2017");
t = cec_table("cec2017");
list = o.functions;
if isempty(list)
    list = [];
    for f = 1:numel(t.table)
        if cec_supported("cec2017", f, dim) && (o.include_f2 || ~any(f == t.excluded))
            list(end + 1) = f; %#ok<AGROW>
        end
    end
    if isempty(list)
        error("ypea:benchmark", "CEC 2017 is defined for dimensions %s, got %s.", mat2str(t.dims), string(dim));
    end
end
problems = cell(1, numel(list));
for k = 1:numel(list)
    problems{k} = ypea.benchmarks.cec2017_problem(list(k), dim);
end
end
