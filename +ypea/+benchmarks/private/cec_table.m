function t = cec_table(suite)
%CEC_TABLE The functions of a CEC suite, as the official C code defines them.
%   t.table{f} is the spec of function f:
%   struct with kind "basic" and name, kind "hybrid" with gp (the share of each
%   part) and names, or kind "composition" with delta, bias and parts. Each part
%   is {spec, mult, div, r_flag}, and its value is scaled as mult * fit / div
%   (mult empty: not scaled).
%   t.dims, t.bias (optimal value of each function), t.excluded, t.source and
%   t.undefined(f, dim) (true where the C code rejects f at dim).
if suite == "cec2017"
    t = cec2017_table();
else
    t = cec2022_table();
end
end

function t = cec2017_table()
hf05 = h([0.2 0.2 0.3 0.3], "bent_cigar", "hgbat", "rastrigin", "rosenbrock");
hf06 = h([0.2 0.2 0.3 0.3], "escaffer6", "hgbat", "rosenbrock", "schwefel");
hf07 = h([0.1 0.2 0.2 0.2 0.3], "katsuura", "ackley", "grie_rosen", "schwefel", "rastrigin");
hf08 = h([0.2 0.2 0.2 0.2 0.2], "ellips", "ackley", "rastrigin", "hgbat", "discus");
hf09 = h([0.2 0.2 0.2 0.2 0.2], "bent_cigar", "rastrigin", "grie_rosen", "weierstrass", "escaffer6");
ell = {b("ellips"), 10000, 1e10, 1};
ack = {b("ackley"), 1000, 100, 1};
gri = {b("griewank"), 1000, 100, 1};
hap = {b("happycat"), 1000, 1e3, 1};
dis = {b("discus"), 10000, 1e10, 1};
esc = {b("escaffer6"), 10000, 2e7, 1};
ras = {b("rastrigin"), 10000, 1e3, 1};
table = {
    b("bent_cigar")
    b("sum_diff_pow")
    b("zakharov")
    b("rosenbrock")
    b("rastrigin")
    b("schaffer_f7")
    b("bi_rastrigin")
    b("step_rastrigin")
    b("levy17")
    b("schwefel")
    h([0.2 0.4 0.4], "zakharov", "rosenbrock", "rastrigin")
    h([0.3 0.3 0.4], "ellips", "schwefel", "bent_cigar")
    h([0.3 0.3 0.4], "bent_cigar", "rosenbrock", "bi_rastrigin")
    h([0.2 0.2 0.2 0.4], "ellips", "ackley", "schaffer_f7", "rastrigin")
    hf05
    hf06
    hf07
    hf08
    hf09
    h([0.1 0.1 0.2 0.2 0.2 0.2], "hgbat", "katsuura", "ackley", "rastrigin", "schwefel", "schaffer_f7")
    c17([10 20 30], p("rosenbrock"), ell, p("rastrigin"))
    c17([10 20 30], p("rastrigin"), gri, p("schwefel"))
    c17([10 20 30 40], p("rosenbrock"), ack, p("schwefel"), p("rastrigin"))
    c17([10 20 30 40], ack, ell, gri, p("rastrigin"))
    c17([10 20 30 40 50], ras, hap, ack, dis, p("rosenbrock"))
    c17([10 20 20 30 40], esc, p("schwefel"), gri, p("rosenbrock"), ras)
    c17([10 20 30 40 50 60], {b("hgbat"), 10000, 1000, 1}, ras, {b("schwefel"), 10000, 4e3, 1}, ...
        {b("bent_cigar"), 10000, 1e30, 1}, ell, esc)
    c17([10 20 30 40 50 60], ack, gri, dis, p("rosenbrock"), hap, esc)
    c17([10 30 50], {hf05, [], [], 1}, {hf06, [], [], 1}, {hf07, [], [], 1})
    c17([10 30 50], {hf05, [], [], 1}, {hf08, [], [], 1}, {hf09, [], [], 1})
    }';
t = struct();
t.table = table;
t.dims = [2 10 20 30 50 100];
t.bias = 100 * (1:30);
t.excluded = 2;  % F2 was removed from the competition: numerically unstable
t.source = "CEC 2017 official C code (cec17_test_func.cpp) and input data, " + ...
    "https://github.com/P-N-Suganthan/CEC2017-BoundContrained";
t.undefined = @(f, dim) dim == 2 && ((17 <= f && f <= 22) || f >= 29);
end

function t = cec2022_table()
table = {
    b("zakharov")
    b("rosenbrock")
    b("schaffer_f7")
    b("step_rastrigin")
    b("levy22")
    h([0.4 0.4 0.2], "bent_cigar", "hgbat", "rastrigin")
    h([0.1 0.2 0.2 0.2 0.1 0.2], "hgbat", "katsuura", "ackley", "rastrigin", "schwefel", "schaffer_f7")
    h([0.3 0.2 0.2 0.1 0.2], "katsuura", "happycat", "grie_rosen", "schwefel", "ackley")
    c([10 20 30 40 50], [0 200 300 100 400], {b("rosenbrock"), 10000, 1e4, 1}, {b("ellips"), 10000, 1e10, 1}, ...
        {b("bent_cigar"), 10000, 1e30, 1}, {b("discus"), 10000, 1e10, 1}, {b("ellips"), 10000, 1e10, 0})
    c([20 10 10], [0 200 100], {b("schwefel"), [], [], 0}, {b("rastrigin"), [], [], 1}, {b("hgbat"), [], [], 1})
    c([20 20 30 30 20], [0 200 300 400 200], {b("escaffer6"), 10000, 2e7, 1}, {b("schwefel"), [], [], 1}, ...
        {b("griewank"), 1000, 100, 1}, {b("rosenbrock"), [], [], 1}, {b("rastrigin"), 10000, 1e3, 1})
    c([10 20 30 40 50 60], [0 300 500 100 400 200], {b("hgbat"), 10000, 1000, 1}, ...
        {b("rastrigin"), 10000, 1e3, 1}, {b("schwefel"), 10000, 4e3, 1}, {b("bent_cigar"), 10000, 1e30, 1}, ...
        {b("ellips"), 10000, 1e10, 1}, {b("escaffer6"), 10000, 2e7, 1})
    }';
t = struct();
t.table = table;
t.dims = [2 10 20];
t.bias = [300 400 600 800 900 1800 2000 2200 2300 2400 2600 2700];
t.excluded = [];
t.source = "CEC 2022 official C code (cec22_test_func.cpp) and input data, " + ...
    "https://github.com/P-N-Suganthan/2022-SO-BO";
t.undefined = @(f, dim) dim == 2 && 6 <= f && f <= 8;
end

function s = b(name)
s = struct("kind", "basic", "name", name);
end

function s = h(gp, varargin)
s = struct("kind", "hybrid", "gp", gp, "names", string(varargin));
end

function part = p(name)
% a composition part that is not scaled
part = {b(name), [], [], 1};
end

function s = c17(delta, varargin)
% CEC 2017 compositions: the biases are 0, 100, 200, ...
s = c(delta, 100 * (0:numel(delta) - 1), varargin{:});
end

function s = c(delta, bias, varargin)
s = struct("kind", "composition", "delta", delta, "bias", bias, "parts", {varargin});
end
