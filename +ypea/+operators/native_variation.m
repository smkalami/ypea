function [cross, mutate] = native_variation(problem, operators, crossover, mutation, code_crossover, code_mutation)
%NATIVE_VARIATION Crossover and mutation on whole code batches for space="native".
%   For the algorithms whose paper operators are SBX and polynomial
%   mutation (NSGA-II, NSGA-III, SPEA2, MOEA/D). Each variable gets its user
%   operators, then the native crossover and mutation, then its native
%   defaults. Real variables (and types without native operators) keep
%   code_crossover and code_mutation on their slice of the codes, so a
%   problem with only Real variables gives exactly the run of
%   space="encoded". code_crossover(x1, x2, rng) returns [y1, y2] and
%   code_mutation(x, rng) returns y.
ops = ypea.operators.NativeOperators(problem, operators, "crossover", crossover, "mutation", mutation, ...
    "code_types", "ypea.Real");
cross = @cross_;
mutate = @mutate_;

    function [y1, y2] = cross_(x1, x2, rng)
        out = ops.apply("crossover", {x1, x2}, rng, @(a, b) pair(code_crossover, a, b, rng));
        y1 = out{1};
        y2 = out{2};
    end

    function y = mutate_(x, rng)
        out = ops.apply("mutate", {x}, rng, @(a) {code_mutation(a, rng)});
        y = out{1};
    end
end

function c = pair(fn, a, b, rng)
[y1, y2] = fn(a, b, rng);
c = {y1, y2};
end
