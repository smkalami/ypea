function p = orlib_gap(index)
%ORLIB_GAP Problem c515-index (5 machines, 15 jobs, maximization) of the bundled OR-Library file gap1.
%   p = ypea.problems.orlib_gap(index=1), index from 1 to 5. See
%   data/NOTICE-allocation.md for the source and license.
if nargin < 1
    index = 1;
end
if ~any(index == 1:5)
    error("ypea:problem", "index must be from 1 to 5.");
end
folder = fileparts(mfilename("fullpath"));
problems = ypea.problems.read_orlib_gap(fullfile(folder, "data", "gap_orlib_gap1.txt"));
p = problems{index};
end
