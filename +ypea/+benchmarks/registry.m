function reg = registry()
%REGISTRY The classic benchmark functions and their standard settings.
%   A struct array with one element per function, in the order of
%   ypea.benchmarks.names(). Fields:
%   name          the function name
%   fn            the function: f = fn(x), x with one point per row
%   lb, ub        the standard search bounds
%   x_opt         the optimum location in dimension d: x_opt(d) is a 1 x d row
%   f_opt         the optimum value in dimension d: f_opt(d)
%   source        where the definition comes from
%   transformable false when the optimum holds only inside the standard
%                 bounds, so shift and rotation are not allowed
jy = "Jamil and Yang (2013)";
yao = "Yao, Liu and Lin (1999)";
cec = "CEC 2017 technical report (Awad et al. 2016)";
st = -2.903534027771177;

list = {
    % name, lb, ub, optimal coordinate (number or function of d), optimum value (number, function of d, or [] for f(x_opt)), source
    "sphere", -100, 100, 0, 0, yao
    "ellipsoid", -100, 100, 0, 0, cec
    "sum_squares", -10, 10, 0, 0, jy
    "schwefel_1_2", -100, 100, 0, 0, jy
    "schwefel_2_21", -100, 100, 0, 0, jy
    "schwefel_2_22", -10, 10, 0, 0, jy
    "schwefel_2_26", -500, 500, ypea.benchmarks.schwefel_x(), 0, yao + ", " + cec
    "rosenbrock", -30, 30, 1, 0, jy
    "rastrigin", -5.12, 5.12, 0, 0, yao
    "ackley", -32.768, 32.768, 0, 0, yao
    "griewank", -600, 600, 0, 0, jy
    "levy", -10, 10, 1, 0, cec
    "zakharov", -5, 10, 0, 0, jy
    "step", -100, 100, 0, 0, yao + ", " + jy
    "quartic", -1.28, 1.28, 0, 0, yao
    "alpine1", -10, 10, 0, 0, jy
    "styblinski_tang", -5, 5, st, @(d) d * ypea.benchmarks.styblinski_tang(st), jy
    "dixon_price", -10, 10, @(d) 2 .^ (-(2 .^ (1:d) - 2) ./ 2 .^ (1:d)), 0, jy
    "michalewicz", 0, pi, @ypea.benchmarks.michalewicz_optimum, [], jy
    "salomon", -100, 100, 0, 0, jy
    "weierstrass", -0.5, 0.5, 0, 0, cec + ", bounds from CEC 2005"
    "happy_cat", -100, 100, -1, 0, cec
    "hgbat", -100, 100, -1, 0, cec
    "expanded_schaffer_f6", -100, 100, 0, 0, cec
    "bent_cigar", -100, 100, 0, 0, cec
    "discus", -100, 100, 0, 0, cec
    };

reg = struct("name", {}, "fn", {}, "lb", {}, "ub", {}, "x_opt", {}, "f_opt", {}, ...
    "source", {}, "transformable", {});
for k = 1:size(list, 1)
    e.name = list{k, 1};
    e.fn = str2func("ypea.benchmarks." + e.name);
    e.lb = list{k, 2};
    e.ub = list{k, 3};
    x = list{k, 4};
    if isa(x, "function_handle")
        e.x_opt = x;
    else
        e.x_opt = @(d) repmat(x, 1, d);
    end
    f = list{k, 5};
    if isempty(f)
        fn = e.fn;
        xo = e.x_opt;
        e.f_opt = @(d) fn(xo(d));
    elseif isa(f, "function_handle")
        e.f_opt = f;
    else
        e.f_opt = @(d) f;
    end
    e.source = list{k, 6};
    % outside [0, pi] the Michalewicz terms reach lower values, so shift and rotation would move the optimum
    e.transformable = e.name ~= "michalewicz";
    reg(end + 1) = e; %#ok<AGROW>
end
end
