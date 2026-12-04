function problems = mknap1()
%MKNAP1 The 7 multidimensional knapsack problems of OR-Library file mknap1 (Petersen 1967), bundled.
%   Returns a cell array of ypea.Problem. See data/NOTICE.md for the source and license.
folder = fileparts(mfilename("fullpath"));
problems = ypea.problems.read_orlib_mknap(fullfile(folder, "data", "mknap1.txt"));
end
