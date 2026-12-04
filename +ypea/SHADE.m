classdef SHADE < ypea.internal.HistoryDE
    %SHADE Success History based Adaptive DE (Tanabe and Fukunaga, 2013).
    %   Strategy DE/current-to-pbest/1/bin with an archive. Each trial vector
    %   i picks a random memory slot r and draws CR_i ~ N(M_CR[r], 0.1)
    %   clipped to [0, 1] and F_i ~ Cauchy(M_F[r], 0.1), drawn again while
    %   F_i <= 0 and truncated to 1. Its pbest rate p_i is uniform in
    %   [2/N, p_best_max]. After each iteration with at least one success,
    %   slot k (cycling through the memory) gets the weighted Lehmer mean of
    %   S_F and the weighted arithmetic mean of S_CR, with weights
    %   proportional to the improvements. All slots start at 0.5.
    %
    %   Settings
    %   pop_size      Population size N (default 100).
    %   memory_size   H, the number of memory slots (default 100).
    %   archive_rate  The archive holds at most round(archive_rate * N)
    %                 members (default 1).
    %   p_best_max    Upper limit of p_i (default 0.2).
    %   and the common settings of ypea.Algorithm.
    %
    %   Reference: R. Tanabe and A. Fukunaga, "Success-history based
    %   parameter adaptation for differential evolution", IEEE Congress on
    %   Evolutionary Computation (CEC 2013), 71 to 78.

    properties (Constant)
        name = "Success History based Adaptive Differential Evolution"
        short_name = "SHADE"
    end

    properties
        memory_size = 100
        archive_rate = 1
        p_best_max = 0.2
    end

    methods
        function obj = SHADE(varargin)
            obj@ypea.internal.HistoryDE(varargin{:});
        end

        function validate(obj)
            validate@ypea.internal.HistoryDE(obj);
            check = @ypea.internal.check;
            check(ypea.internal.is_int(obj.memory_size, 1), "memory_size must be a positive integer");
            check(ypea.internal.is_real(obj.archive_rate, 0), "archive_rate must be a number >= 0");
            check(ypea.internal.is_real(obj.p_best_max, 0, 1) && obj.p_best_max > 0, "p_best_max must be in (0, 1]");
        end
    end

    methods (Access = protected)
        function p = p_rates(obj, n)
            low = 2 / n;
            p = obj.rng.uniform(low, max(low, obj.p_best_max), n, 1);
        end
    end
end
