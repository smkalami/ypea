classdef NativeCrossover < ypea.operators.Crossover
    %NATIVECROSSOVER A crossover on the decoded values of the variables of the classes in types.
    %   op = ypea.operators.NativeCrossover(fn, types)
    %   fn(x1, x2, rng) takes two decoded batches of one variable and returns
    %   two, for example
    %       ypea.operators.NativeCrossover(@ypea.operators.uniform_crossover, "Integer")

    properties (SetAccess = private)
        fn  % function handle [y1, y2] = fn(x1, x2, rng)
    end

    methods
        function obj = NativeCrossover(fn, types)
            check_fn(fn, 3, "fn(x1, x2, rng)");
            obj.fn = fn;
            obj.space = "native";
            obj.types = type_names(types);
        end

        function [y1, y2] = apply(obj, x1, x2, rng)
            [y1, y2] = obj.fn(x1, x2, rng);
        end

        function s = describe(obj)
            s = sprintf("NativeCrossover(%s, %s)", func2str(obj.fn), strjoin(obj.types, ", "));
        end
    end
end
