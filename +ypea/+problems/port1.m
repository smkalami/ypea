function [mean_return, cov_matrix, frontier] = port1()
%PORT1 The Hang Seng portfolio data of OR-Library (port1): 31 assets.
%   [mean_return, cov_matrix, frontier] = ypea.problems.port1()
%
%   mean_return  the mean weekly return of each asset, 1 x 31.
%   cov_matrix   the covariance matrix of the returns, 31 x 31.
%   frontier     2000 points of the unconstrained efficient frontier as
%                (return, variance) pairs, 2000 x 2, from the file portef1.
%
%   T.-J. Chang, N. Meade, J. E. Beasley and Y. M. Sharaiha, "Heuristics for
%   cardinality constrained portfolio optimisation", Computers and
%   Operations Research 27, 2000, 1271 to 1302. Data from OR-Library
%   (J. E. Beasley, MIT license), see data/NOTICE.md.
folder = fullfile(fileparts(mfilename("fullpath")), "data");
t = sscanf(fileread(fullfile(folder, "port1.txt")), "%f");
n = t(1);
values = reshape(t(2:1 + 2 * n), 2, n)';
mean_return = values(:, 1)';
sd = values(:, 2);
pairs = reshape(t(2 + 2 * n:end), 3, [])';
correlation = zeros(n);
for k = 1:size(pairs, 1)
    i = pairs(k, 1);
    j = pairs(k, 2);
    correlation(i, j) = pairs(k, 3);
    correlation(j, i) = pairs(k, 3);
end
cov_matrix = correlation .* (sd * sd');
frontier = reshape(sscanf(fileread(fullfile(folder, "portef1.txt")), "%f"), 2, [])';
end
