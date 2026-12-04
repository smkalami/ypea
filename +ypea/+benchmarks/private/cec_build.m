function fn = cec_build(suite, f, dim)
%CEC_BUILD One CEC function at one dimension: a struct with suite, number, dim,
%   spec, bias, shift, M, S and call, a function handle of points x (n x dim)
%   that returns a column of values. The official data is sliced the way the C
%   code reads it. Errors when the C code does not define f at dim.
t = cec_table(suite);
if ~cec_supported(suite, f, dim)
    error("ypea:benchmark", "%s has no function %s at dimension %s.", suite, string(f), string(dim));
end
spec = t.table{f};
c = 1;
if spec.kind == "composition"
    c = numel(spec.parts);
end
keys = cec_keys(f, dim, spec);
data = load(cec_file(suite), keys{:});
shift = data.(keys{1})(:, 1:dim);
M = row_major(data.(keys{2}));  % the C code reads the file as one long row
if spec.kind == "composition"
    shift = shift(1:c, :);
    Ms = zeros(dim, dim, c);
    for i = 1:c
        Ms(:, :, i) = reshape(M((i - 1) * dim * dim + 1:i * dim * dim), dim, dim).';
    end
    M = Ms;
else
    shift = shift(1, :);
    M = reshape(M(1:dim * dim), dim, dim).';
end
S = [];
if numel(keys) == 3
    S = double(row_major(data.(keys{3})));
    if spec.kind == "composition"
        S = reshape(S(1:c * dim), dim, c).';
    else
        S = S(1:dim);
    end
end
fn = struct("suite", suite, "number", f, "dim", dim, "spec", spec, "bias", t.bias(f), ...
    "shift", shift, "M", M, "S", S);
fn.call = @(x) evaluate(fn, x);
end

function v = row_major(A)
% the values of A row after row, as one row
v = reshape(A.', 1, []);
end

function f = evaluate(fn, x)
x = double(x);
if size(x, 2) ~= fn.dim
    error("ypea:benchmark", "%s_f%d_d%d expects points with %d values (one point per row), got size %s.", ...
        fn.suite, fn.number, fn.dim, fn.dim, mat2str(size(x)));
end
f = cec_eval(fn.spec, x, fn.shift, fn.M, fn.S, 1) + fn.bias;
end
