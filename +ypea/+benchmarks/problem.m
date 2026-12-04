function p = problem(name, dim, varargin)
%PROBLEM A classic benchmark as a vectorized ypea.Problem with one variable x.
%   p = ypea.benchmarks.problem(name, dim, shift=false, rotate=false, seed=0)
%
%   name      One of ypea.benchmarks.names().
%   dim       Number of dimensions.
%   shift     Move the optimum to a random point in the central 80 percent
%             of the bounds.
%   rotate    Rotate the function around its optimum with a random
%             orthogonal matrix.
%   seed      Seed of the shift and the rotation. The shift does not depend
%             on rotate, and the rotation does not depend on shift.
%   bounds    {lb, ub} instead of the standard bounds.
%   x_opt     A given optimum location (1 x dim) instead of a random shift.
%   rotation  A given orthogonal matrix (dim x dim) instead of a random one.
%
%   The objective is f(z) with z = z_opt + (x - x_opt) R', where z_opt is
%   the optimum of the base function, so f(x_opt) is exactly the optimum
%   value. MATLAB draws its own shift and rotation, so the same seed gives a
%   different instance than the Python version. Pass x_opt and rotation to
%   build a given instance.
%
%   info holds x_opt (the optimum location), bounds, source, shift (the
%   vector o such that z = (x - o) R' is the base function argument, or []),
%   rotate (the matrix or []) and seed.
defaults = struct("shift", false, "rotate", false, "seed", 0, "bounds", [], "x_opt", [], "rotation", []);
o = ypea.internal.parse_args(varargin, ["shift", "rotate", "seed"], defaults, "ypea.benchmarks.problem");
name = string(name);
reg = ypea.benchmarks.registry();
k = find([reg.name] == name, 1);
if isempty(k)
    error("ypea:benchmark", "Unknown benchmark ""%s"". Choose from: %s.", name, strjoin([reg.name], ", "));
end
b = reg(k);
if ~ypea.internal.is_int(dim, 1) || (dim < 2 && any(name == ["rosenbrock", "dixon_price", "levy"]))
    error("ypea:benchmark", "%s: dimension %s is too small.", name, string(dim));
end
dim = double(dim);
shifted = logical(o.shift) || ~isempty(o.x_opt);
rotated = logical(o.rotate) || ~isempty(o.rotation);
if (shifted || rotated) && ~b.transformable
    error("ypea:benchmark", "%s: the optimum is known only inside the standard bounds, " + ...
        "so it cannot be shifted or rotated.", name);
end
if isempty(o.bounds)
    lb = b.lb;
    ub = b.ub;
else
    lb = o.bounds{1};
    ub = o.bounds{2};
end
lb = double(lb) + zeros(1, dim);
ub = double(ub) + zeros(1, dim);
seed = o.seed;

z_opt = b.x_opt(dim);
x_opt = z_opt;
R = [];
shift_vector = [];
if shifted
    if isempty(o.x_opt)
        s = RandStream("mrg32k3a", "Seed", seed);
        s.Substream = 1;
        center = (lb + ub) / 2;
        half = 0.8 * (ub - lb) / 2;
        x_opt = center - half + 2 * half .* rand(s, 1, dim);
    else
        x_opt = reshape(double(o.x_opt), 1, []);
        if numel(x_opt) ~= dim
            error("ypea:benchmark", "x_opt must have %d values.", dim);
        end
    end
end
if rotated
    if isempty(o.rotation)
        s = RandStream("mrg32k3a", "Seed", seed);
        s.Substream = 2;
        R = random_rotation(dim, s);
    else
        R = double(o.rotation);
        if ~isequal(size(R), [dim dim])
            error("ypea:benchmark", "rotation must be a %d x %d matrix.", dim, dim);
        end
    end
end
fn = b.fn;
if shifted || rotated
    objective = @transformed;
    if isempty(R)
        shift_vector = x_opt - z_opt;
    else
        shift_vector = x_opt - z_opt * R;
    end
else
    objective = @plain;
end

tag = name + "_d" + dim;
if shifted
    tag = tag + "_shifted";
end
if rotated
    tag = tag + "_rotated";
end
info_seed = [];
if shifted || rotated
    tag = tag + "_s" + seed;
    info_seed = seed;
end
info = struct("x_opt", x_opt, "bounds", {{lb, ub}}, "source", b.source, ...
    "shift", shift_vector, "rotate", R, "seed", info_seed);
p = ypea.Problem(vars=ypea.Real("x", shape=dim, lb=lb, ub=ub), objective=objective, ...
    vectorized=true, name=tag, optimum=b.f_opt(dim), info=info);

    % nested functions report nargout = 1, so the problem knows there are no constraints
    function f = plain(sol)
        f = fn(sol.x);
    end

    function f = transformed(sol)
        y = sol.x - x_opt;
        if ~isempty(R)
            y = y * R';
        end
        f = fn(z_opt + y);
    end
end

function q = random_rotation(d, s)
% A random orthogonal d x d matrix, uniformly distributed (Haar measure): the Q
% factor of the QR decomposition of a Gaussian matrix, with the column signs
% fixed so the diagonal of R is positive (Mezzadri 2007).
[q, r] = qr(randn(s, d, d));
signs = ones(1, d);
signs(diag(r)' < 0) = -1;
q = q .* signs;
end
