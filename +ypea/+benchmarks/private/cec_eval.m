function f = cec_eval(spec, x, o, M, S, r_flag)
%CEC_EVAL Value of a CEC function spec at the points x (n x d), a column.
%   A port of the official C code (cec17_test_func.cpp and cec22_test_func.cpp)
%   with its exact behavior, including the details that differ from the
%   technical reports. o is the shift (a row, or one row per composition part),
%   M the rotation (d x d, or d x d x parts), S the 1-based shuffle (a row, or
%   one row per part, or []).
%
%   The C functions share two buffers, y and z, and a few functions read the
%   wrong one. Those cases are kept on purpose and marked in the comments.
switch spec.kind
    case "basic"
        f = basic(spec.name, x, o, M, 1, r_flag);
    case "hybrid"
        f = hybrid(spec.gp, spec.names, x, o, M, S, 1, r_flag);
    otherwise
        parts = spec.parts;
        fits = zeros(size(x, 1), numel(parts));
        for i = 1:numel(parts)
            part = parts{i};
            Si = [];
            if ~isempty(S)
                Si = S(i, :);
            end
            fit = cec_eval(part{1}, x, o(i, :), M(:, :, i), Si, part{4});
            if ~isempty(part{2})
                fit = part{2} * fit / part{3};
            end
            fits(:, i) = fit;
        end
        f = cf_cal(x, o(1:numel(parts), :), spec.delta, spec.bias, fits);
end
end

function [z, y] = sr(x, o, M, rate, s_flag, r_flag)
% shift, shrink and rotate, as sr_func does. y is the value before the rotation
% (the C buffer y when it is written). C: z(i) = sum_j y(j) * M(i, j)
if s_flag
    y = (x - o) * rate;
else
    y = x * rate;
end
if r_flag
    z = y * M.';
else
    z = y;
end
end

function f = basic(name, x, o, M, s_flag, r_flag)
if name == "bi_rastrigin"
    f = bi_rastrigin(x, o, M, s_flag, r_flag);
    return
end
if name == "schaffer_f7"
    % the C code reads the buffer y (shifted, not rotated) instead of z, so the
    % rotation has no effect
    [~, y] = sr(x, o, M, 1, s_flag, r_flag);
    f = schaffer_f7(y);
    return
end
rates = struct("rosenbrock", 2.048 / 100, "weierstrass", 0.5 / 100, "griewank", 600 / 100, ...
    "rastrigin", 5.12 / 100, "step_rastrigin", 5.12 / 100, "schwefel", 1000 / 100, "katsuura", 5 / 100, ...
    "grie_rosen", 5 / 100, "happycat", 5 / 100, "hgbat", 5 / 100);
rate = 1;
if isfield(rates, name)
    rate = rates.(name);
end
z = sr(x, o, M, rate, s_flag, r_flag);
switch name
    case "bent_cigar"
        f = z(:, 1) .^ 2 + sum(1e6 * z(:, 2:end) .^ 2, 2);
    case "discus"
        f = 1e6 * z(:, 1) .^ 2 + sum(z(:, 2:end) .^ 2, 2);
    case "ellips"
        k = size(z, 2);
        f = sum(10 .^ (6 * (0:k - 1) / (k - 1)) .* z .^ 2, 2);
    case "sum_diff_pow"
        % C calls abs() on a double here, whose meaning depends on the compiler, so fabs is used
        f = sum(abs(z) .^ (1:size(z, 2)), 2);
    case "zakharov"
        s1 = sum(z .^ 2, 2);
        s2 = sum(0.5 * (1:size(z, 2)) .* z, 2);
        f = s1 + s2 .^ 2 + s2 .^ 4;
    case "levy17"
        % CEC 2017 uses w = 1 + (z - 1)/4, so the minimum is at z = 1, not at z = 0
        f = levy(z, 1);
    case "levy22"
        f = levy(z, 0);
    case "rosenbrock"
        z = z + 1;
        f = sum(100 * (z(:, 1:end - 1) .^ 2 - z(:, 2:end)) .^ 2 + (z(:, 1:end - 1) - 1) .^ 2, 2);
    case "ackley"
        k = size(z, 2);
        s1 = -0.2 * sqrt(sum(z .^ 2, 2) / k);
        s2 = sum(cos(2 * pi * z), 2) / k;
        f = exp(1) - 20 * exp(s1) - exp(s2) + 20;
    case "weierstrass"
        k = size(z, 2);
        s = zeros(size(z));
        s0 = 0;
        for j = 0:20
            s = s + 0.5 ^ j * cos(2 * pi * 3 ^ j * (z + 0.5));
            s0 = s0 + 0.5 ^ j * cos(2 * pi * 3 ^ j * 0.5);
        end
        f = sum(s, 2) - k * s0;
    case "griewank"
        p = prod(cos(z ./ sqrt(1:size(z, 2))), 2);
        f = 1 + sum(z .^ 2, 2) / 4000 - p;
    case {"rastrigin", "step_rastrigin"}
        % the C pre-loop of step_rastrigin_func edits the buffer y, which sr_func then
        % overwrites, so step_rastrigin is plain Rastrigin
        f = sum(z .^ 2 - 10 * cos(2 * pi * z) + 10, 2);
    case "schwefel"
        f = schwefel(z);
    case "katsuura"
        k = size(z, 2);
        temp = zeros(size(z));
        for j = 1:32
            t = 2 ^ j * z;
            temp = temp + abs(t - floor(t + 0.5)) / 2 ^ j;
        end
        f = prod((1 + (1:k) .* temp) .^ (10 / k ^ 1.2), 2);
        c = 10 / k / k;
        f = f * c - c;
    case "grie_rosen"
        z = z + 1;
        zn = circshift(z, -1, 2);  % the last pair wraps to the first variable
        t = 100 * (z .^ 2 - zn) .^ 2 + (z - 1) .^ 2;
        f = sum(t .* t / 4000 - cos(t) + 1, 2);
    case "escaffer6"
        t = z .^ 2 + circshift(z, -1, 2) .^ 2;
        f = sum(0.5 + (sin(sqrt(t)) .^ 2 - 0.5) ./ (1 + 0.001 * t) .^ 2, 2);
    case "happycat"
        k = size(z, 2);
        z = z - 1;
        r2 = sum(z .* z, 2);
        s = sum(z, 2);
        f = abs(r2 - k) .^ 0.25 + (0.5 * r2 + s) / k + 0.5;
    case "hgbat"
        k = size(z, 2);
        z = z - 1;
        r2 = sum(z .* z, 2);
        s = sum(z, 2);
        f = abs(r2 .^ 2 - s .^ 2) .^ 0.5 + (0.5 * r2 + s) / k + 0.5;
end
end

function f = levy(z, c)
w = 1 + (z - c) / 4;
term1 = sin(pi * w(:, 1)) .^ 2;
term3 = (w(:, end) - 1) .^ 2 .* (1 + sin(2 * pi * w(:, end)) .^ 2);
wi = w(:, 1:end - 1);
f = term1 + sum((wi - 1) .^ 2 .* (1 + 10 * sin(pi * wi + 1) .^ 2), 2) + term3;
end

function f = schaffer_f7(y)
k = size(y, 2);
s = (y(:, 1:end - 1) .^ 2 + y(:, 2:end) .^ 2) .^ 0.5;
t = sin(50 * s .^ 0.2);
f = sum(s .^ 0.5 + s .^ 0.5 .* t .* t, 2);
f = f .* f / (k - 1) / (k - 1);
end

function f = schwefel(z)
k = size(z, 2);
z = z + 4.209687462275036e002;
m = rem(abs(z), 500);
high = -(500 - m) .* sin((500 - m) .^ 0.5) + ((z - 500) / 100) .^ 2 / k;
low = -(-500 + m) .* sin((500 - m) .^ 0.5) + ((z + 500) / 100) .^ 2 / k;
g = -z .* sin(abs(z) .^ 0.5);
g(z > 500) = high(z > 500);
g(z < -500) = low(z < -500);
f = sum(g, 2) + 4.189828872724338e002 * k;
end

function f = bi_rastrigin(x, o, M, s_flag, r_flag)
% Lunacek bi-Rastrigin. The sign flip uses o(1:k) even inside a hybrid function.
k = size(x, 2);
mu0 = 2.5;
d = 1;
s = 1 - 1 / (2 * (k + 20) ^ 0.5 - 8.2);
mu1 = -(((mu0 * mu0 - d) / s) ^ 0.5);
if s_flag
    y = x - o;
else
    y = x;
end
y = y * (10 / 100);
z = 2 * y;
flip = o(1:k) < 0;
z(:, flip) = -z(:, flip);
t = z + mu0;
tmp1 = sum((t - mu0) .^ 2, 2);
tmp2 = sum((t - mu1) .^ 2, 2) * s + d * k;
if r_flag
    zr = z * M.';
else
    zr = z;
end
c = sum(cos(2 * pi * zr), 2);
f = min(tmp1, tmp2) + 10 * (k - c);
end

function f = hybrid(gp, names, x, o, M, S, s_flag, r_flag)
nx = size(x, 2);
z = sr(x, o, M, 1, s_flag, r_flag);
y = z(:, S);  % the shuffle data is 1 based
sizes = ceil(gp(1:end - 1) * nx);  % the float product, as in C
sizes(end + 1) = nx - sum(sizes);
f = zeros(size(x, 1), 1);
g = 0;
for i = 1:numel(names)
    k = sizes(i);
    if names(i) == "schaffer_f7"
        % C reads y(1:k) of the whole shuffled vector, not its own segment
        fit = schaffer_f7(y(:, 1:k));
    else
        fit = basic(names(i), y(:, g + 1:g + k), o(1:k), M, 0, 0);
    end
    f = f + fit;
    g = g + k;
end
end

function f = cf_cal(x, shifts, delta, bias, fit)
% composition weights, as cf_cal computes them. shifts has one row per part
INF = 1.0e99;  % the C code uses this finite value, not infinity
nx = size(x, 2);
c = size(shifts, 1);
fit = fit + bias;
w = zeros(size(x, 1), c);
for i = 1:c
    w(:, i) = sum((x - shifts(i, :)) .^ 2, 2);
end
safe = w;
safe(w == 0) = 1;
w2 = (1 ./ safe) .^ 0.5 .* exp(-safe / 2 / nx ./ delta .^ 2);
w2(w == 0) = INF;
w_sum = sum(w2, 2);
zero = max(w2, [], 2) == 0;
w2(zero, :) = 1;
w_sum(zero) = numel(delta);
f = sum(w2 ./ w_sum .* fit, 2);
end
