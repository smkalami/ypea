classdef LSHADE < ypea.internal.HistoryDE
    %LSHADE SHADE with Linear Population Size Reduction (Tanabe and Fukunaga, 2014).
    %   Works like SHADE with three changes. The pbest rate p is fixed. CR is
    %   updated with the weighted Lehmer mean, and a slot gets the terminal
    %   value (NaN in m_cr) when it already has it or when all successful CR
    %   values are 0. Trial vectors from a terminal slot use CR = 0. After
    %   each iteration the population shrinks to
    %   round(N_init + (N_min - N_init) * progress), and the worst members
    %   are removed.
    %
    %   The progress is nfe / max_nfe when max_nfe is set. Otherwise it is
    %   the share of the planned iterations used, so the population still
    %   reaches N_min at the end of the run. Set max_nfe: when max_iter ends
    %   the run first, the population stops shrinking early.
    %
    %   Settings
    %   pop_size      Initial population size N_init. Empty (the default)
    %                 gives 18 n, where n is the number of codes.
    %   min_pop_size  Final population size N_min (default 4).
    %   memory_size   H, the number of memory slots (default 6).
    %   archive_rate  The archive holds at most round(archive_rate * N)
    %                 members, where N is the current population size
    %                 (default 2.6).
    %   p_best_rate   p, the fraction of the best members that pbest is drawn
    %                 from (default 0.11).
    %   and the common settings of ypea.Algorithm.
    %
    %   Reference: R. Tanabe and A. Fukunaga, "Improving the search
    %   performance of SHADE using linear population size reduction", IEEE
    %   Congress on Evolutionary Computation (CEC 2014), 1658 to 1665.

    properties (Constant)
        name = "Success History based Adaptive Differential Evolution with Linear Population Size Reduction"
        short_name = "L-SHADE"
    end

    properties
        min_pop_size = 4
        memory_size = 6
        archive_rate = 2.6
        p_best_rate = 0.11
    end

    properties (SetAccess = protected, Transient)
        n_init = []
    end

    methods
        function obj = LSHADE(varargin)
            obj@ypea.internal.HistoryDE(varargin{:});
        end

        function validate(obj)
            validate@ypea.internal.HistoryDE(obj);
            check = @ypea.internal.check;
            check(ypea.internal.is_int(obj.min_pop_size, 4), "min_pop_size must be an integer >= 4");
            check(isempty(obj.pop_size) || obj.pop_size >= obj.min_pop_size, "pop_size must be at least min_pop_size");
            check(ypea.internal.is_int(obj.memory_size, 1), "memory_size must be a positive integer");
            check(ypea.internal.is_real(obj.archive_rate, 0), "archive_rate must be a number >= 0");
            check(ypea.internal.is_real(obj.p_best_rate, 0, 1) && obj.p_best_rate > 0, "p_best_rate must be in (0, 1]");
        end

        function n = planned_size(obj)
            %PLANNED_SIZE Population size the linear reduction gives at the current point of the run.
            if ~isempty(obj.max_nfe)
                progress_ = (obj.nfe - obj.nfe0) / obj.max_nfe;
            else
                progress_ = obj.iter / obj.planned_iterations(obj.n_init);
            end
            n = ypea.LSHADE.reduced_size(obj.n_init, obj.min_pop_size, progress_);
        end
    end

    methods (Static)
        function n = reduced_size(n_init, n_min, progress)
            %REDUCED_SIZE round(n_init + (n_min - n_init) * min(progress, 1)), halves to even as in Python.
            n = ypea.internal.round_even(n_init + (n_min - n_init) * min(progress, 1));
        end
    end

    methods (Access = protected)
        function init_defaults(obj)
            obj.pop_size = [];
            obj.auto_pop_size = true;
        end

        function tf = lshade_cr(~)
            tf = true;
        end

        function n = initial_size(obj)
            if isempty(obj.pop_size)
                obj.n_init = max(18 * obj.dim, obj.min_pop_size);
            else
                obj.n_init = obj.pop_size;
            end
            n = obj.n_init;
        end

        function p = p_rates(obj, n)
            p = repmat(obj.p_best_rate, n, 1);
        end

        function resize(obj)
            n = obj.planned_size();
            if n < length(obj.pop)
                ranked = obj.sorted(obj.pop);
                obj.pop = ranked.rows(1:n);
            end
        end
    end
end
