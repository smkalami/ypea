function p = read_qaplib(path, optimum)
%READ_QAPLIB Read a QAPLIB .dat file (n, then the matrices A and B) and return the QAP problem.
%   p = ypea.problems.read_qaplib(path, optimum=[])
%
%   A is the flow and B the distance, so the cost is the sum of
%   A(i, j) * B(p(i), p(j)). optimum defaults to the QAPLIB value for the
%   instances in ypea.problems.QAPLIB_OPTIMA. QAPLIB files are not bundled:
%   download them from https://coral.ise.lehigh.edu/data-sets/qaplib/
if nargin < 2
    optimum = [];
end
t = sscanf(fileread(path), "%f");
n = t(1);
if numel(t) < 1 + 2 * n * n
    error("ypea:read", "%s: expected %d matrix entries after n = %d.", path, 2 * n * n, n);
end
A = reshape(t(2:1 + n * n), n, n)';  % the file lists the matrices row by row
B = reshape(t(2 + n * n:1 + 2 * n * n), n, n)';
[~, name] = fileparts(path);
name = string(name);
optima = ypea.problems.QAPLIB_OPTIMA();
if isempty(optimum) && isKey(optima, name)
    optimum = optima(name);
end
p = ypea.problems.qap(A, B, name=name, optimum=optimum, source="QAPLIB " + name);
end
