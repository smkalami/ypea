classdef MultiBenchmark
    %MULTIBENCHMARK Metadata of a multi-objective benchmark (see ypea.benchmarks.multi_registry).
    %   fn           the function: f = fn(x) for ZDT, fn(x, m) for DTLZ, fn(x, m, k) for WFG
    %   suite        "ZDT", "DTLZ" or "WFG"
    %   default_dim  the usual dimension for m objectives: default_dim(m)
    %   front        the shape of the true Pareto front, for example "concave"
    %   n_obj        2 for ZDT, [] for the scalable suites
    %   default_m    the default number of objectives (2 for ZDT, 3 otherwise)
    %   binary       true for ZDT5, whose variables are bits
    %   sense        "min": all objectives are minimized
    %   [lb, ub] = b.bounds(d) gives the lower and upper bounds (1 x d).

    properties (SetAccess = immutable)
        name
        fn
        suite
        default_dim
        lower
        upper
        front
        n_obj = []
        default_m = 2
        binary = false
        sense = "min"
    end

    methods
        function obj = MultiBenchmark(name, fn, suite, default_dim, lower, upper, front, n_obj, default_m, binary)
            obj.name = name;
            obj.fn = fn;
            obj.suite = suite;
            obj.default_dim = default_dim;
            obj.lower = lower;
            obj.upper = upper;
            obj.front = front;
            obj.n_obj = n_obj;
            obj.default_m = default_m;
            obj.binary = binary;
        end

        function [lb, ub] = bounds(obj, d)
            lb = double(obj.lower(d));
            ub = double(obj.upper(d));
        end
    end
end
