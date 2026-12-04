function [cost, perm] = read_qaplib_solution(path)
%READ_QAPLIB_SOLUTION Read a QAPLIB .sln file.
%   [cost, perm] = ypea.problems.read_qaplib_solution(path), with perm a row
%   of locations 1 to n.
t = sscanf(replace(string(fileread(path)), ",", " "), "%f");
n = t(1);
cost = t(2);
perm = t(3:2 + n)';
end
