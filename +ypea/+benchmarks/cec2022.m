function problems = cec2022(dim, varargin)
%CEC2022 CEC 2022 single-objective bound-constrained benchmark problems.
%   problems = ypea.benchmarks.cec2022(dim, functions=[])
%
%   dim        One of 2, 10 and 20.
%   functions  Function numbers. By default, every function the C code
%              defines at dim.
%
%   Returns a cell array of ypea.Problem, each with optimum set to the
%   function's optimal value and info with suite, func (the function number), dim, x_opt and
%   source.
%
%   A port of the official C code cec22_test_func.cpp (Kumar, Price, Mohamed,
%   Hadi and Suganthan, 2021), with the official shift vectors, rotation
%   matrices and shuffle data (see NOTICE.md in the private folder of this
%   package). The search range is [-100, 100] in every dimension. F1 to F12
%   are defined at dimensions 10 and 20, and all but F6, F7 and F8 also at
%   dimension 2.
%
%   Optimal values: 300, 400, 600, 800, 900, 1800, 2000, 2200, 2300, 2400,
%   2600 and 2700.
%
%   The C code differs from the technical report in a few places, and the
%   port follows the C code:
%   - F3 (Schaffer F7, named expanded Schaffer f6 in the report) uses the
%     shifted point without the rotation.
%   - F4 (non continuous Rastrigin) is the plain shifted and rotated
%     Rastrigin function.
%   - In F7, the Schaffer F7 part reads the first variables of the whole
%     shuffled vector instead of its own segment.
%   - F10 has three components, not four.
%
%   Location of the optimum (info x_opt): the shift vector for F1 to F8, and
%   the first shift vector of the compositions F9 to F12.
o = ypea.internal.parse_args(varargin, "functions", struct("functions", []), "ypea.benchmarks.cec2022");
t = cec_table("cec2022");
list = o.functions;
if isempty(list)
    list = [];
    for f = 1:numel(t.table)
        if cec_supported("cec2022", f, dim)
            list(end + 1) = f; %#ok<AGROW>
        end
    end
    if isempty(list)
        error("ypea:benchmark", "CEC 2022 is defined for dimensions %s, got %s.", mat2str(t.dims), string(dim));
    end
end
problems = cell(1, numel(list));
for k = 1:numel(list)
    problems{k} = ypea.benchmarks.cec2022_problem(list(k), dim);
end
end
