classdef TLBO < ypea.Algorithm
    %TLBO Teaching-Learning-Based Optimization (Rao, Savsani and Vakharia, 2011).
    %   Each iteration has two phases, and each phase evaluates pop_size new
    %   solutions.
    %
    %   Teacher phase: the teacher is the best learner of the class. Every
    %   learner moves by r * (teacher - TF * mean), where mean is the mean of
    %   the class, r is uniform in [0, 1] per component and the teaching
    %   factor TF is 1 or 2 at random for each learner.
    %
    %   Learner phase: every learner i picks a random partner j (not i). It
    %   moves by r * (x_i - x_j) (away from j) if it is better than j,
    %   otherwise by r * (x_j - x_i) (toward j).
    %
    %   In both phases a new solution replaces the learner only if it is
    %   strictly better.
    %
    %   TLBO has no settings beyond the common ones of ypea.Algorithm
    %   (pop_size must be at least 2).
    %
    %   Unlike the paper, each phase updates all learners at once, from the
    %   same class. An iteration costs 2 * pop_size evaluations, while the
    %   paper counts pop_size per generation, so its budgets are half the real
    %   cost.
    %
    %   Reference: R. V. Rao, V. J. Savsani and D. P. Vakharia,
    %   "Teaching-learning-based optimization: A novel method for constrained
    %   mechanical design optimization problems", Computer-Aided Design 43(3),
    %   2011.

    properties (Constant)
        name = "Teaching-Learning-Based Optimization"
        short_name = "TLBO"
    end

    methods
        function obj = TLBO(varargin)
            obj@ypea.Algorithm(varargin{:});
        end

        function validate(obj)
            validate@ypea.Algorithm(obj);
            ypea.internal.check(obj.pop_size >= 2, "TLBO needs pop_size >= 2");
        end
    end

    methods (Access = protected)
        function initialize(obj)
            obj.pop = obj.initial_population();
        end

        function accept(obj, X)
            new = obj.evaluate(X);
            obj.pop = obj.pop.replace(obj.better(new, obj.pop), new);
        end

        function iterate(obj)
            X = obj.pop.X;
            [n, d] = size(X);

            % teacher phase
            teacher = X(obj.argbest(obj.pop), :);
            tf = obj.rng.integers(1, 3, n, 1);
            obj.accept(X + obj.rng.random(n, d) .* (teacher - tf .* mean(X, 1)));

            % learner phase (on the class after the teacher phase)
            X = obj.pop.X;
            j = obj.rng.index(n - 1, n, 1);
            j = j + (j >= (1:n)');     % a partner other than the learner itself
            partner = obj.pop.rows(j);
            away = obj.better(obj.pop, partner);
            step = X(j, :) - X;
            step(away, :) = -step(away, :);
            obj.accept(X + obj.rng.random(n, d) .* step);
        end
    end
end
