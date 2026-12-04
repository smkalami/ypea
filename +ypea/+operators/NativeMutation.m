classdef NativeMutation < ypea.operators.Mutation
    %NATIVEMUTATION A mutation on the decoded values of the variables of the classes in types.
    %   op = ypea.operators.NativeMutation(fn, types)
    %   fn(x, rng) takes a decoded batch of one variable and returns one.

    properties (SetAccess = private)
        fn  % function handle y = fn(x, rng)
    end

    methods
        function obj = NativeMutation(fn, types)
            check_fn(fn, 2, "fn(x, rng)");
            obj.fn = fn;
            obj.space = "native";
            obj.types = type_names(types);
        end

        function y = apply(obj, x, rng)
            y = obj.fn(x, rng);
        end

        function s = describe(obj)
            s = sprintf("NativeMutation(%s, %s)", func2str(obj.fn), strjoin(obj.types, ", "));
        end
    end
end
