classdef HS < ypea.Algorithm
    %HS Harmony Search (Geem, Kim and Loganathan, 2001), continuous version with a bandwidth (Lee and Geem, 2005).
    %   Each iteration creates new_count new harmonies. For every component
    %   of a new harmony, with probability hmcr the value is copied from a
    %   random member of the harmony memory (a new member for each
    %   component). A copied value is then, with probability par, moved by
    %   bandwidth * U(-1, 1). Otherwise the component is random in [0, 1].
    %   The new harmonies join the memory, and the best pop_size are kept.
    %
    %   Unlike Lee and Geem (2005), the bandwidth is a share of each
    %   variable's range that shrinks by fret_width_damp, and a value that
    %   leaves the bounds is clipped.
    %
    %   Settings
    %   pop_size         Harmony memory size (HMS), 10 by default. hms is
    %                    another name for it.
    %   new_count        Number of new harmonies per iteration (default 20).
    %                    new_count=1 is the original algorithm, one new harmony
    %                    per iteration that replaces the worst if it is better.
    %                    The default 20 did better at the same budget in
    %                    benchmark tests.
    %   hmcr             Harmony memory consideration rate (default 0.9).
    %   par              Pitch adjustment rate (default 0.35, within the 0.1 to
    %                    0.5 of Lee and Geem 2005).
    %   fret_width       Initial bandwidth, in code units, where each variable
    %                    spans [0, 1] (default 0.02).
    %   fret_width_damp  The bandwidth is multiplied by this factor after every
    %                    iteration (default 0.99). fret_width_damp=1 keeps the
    %                    bandwidth fixed.
    %   And the common settings of ypea.Algorithm.
    %
    %   References: Z. W. Geem, J. H. Kim and G. V. Loganathan, "A new
    %   heuristic optimization algorithm: Harmony search", Simulation 76(2),
    %   2001. K. S. Lee and Z. W. Geem, "A new meta-heuristic algorithm for
    %   continuous engineering optimization: harmony search theory and
    %   practice", Computer Methods in Applied Mechanics and Engineering 194,
    %   2005.

    properties (Constant)
        name = "Harmony Search"
        short_name = "HS"
    end

    properties
        new_count = 20
        hmcr = 0.9
        par = 0.35
        fret_width = 0.02
        fret_width_damp = 0.99
    end

    properties (Dependent)
        hms  % harmony memory size (another name for pop_size)
    end

    properties (Access = protected, Transient)
        bandwidth = []
    end

    methods
        function obj = HS(varargin)
            obj@ypea.Algorithm(varargin{:});
        end

        function v = get.hms(obj)
            v = obj.pop_size;
        end

        function set.hms(obj, value)
            obj.pop_size = value;
            obj.validate();
        end

        function validate(obj)
            validate@ypea.Algorithm(obj);
            check = @ypea.internal.check;
            check(ypea.internal.is_int(obj.new_count, 1), "new_count must be a positive integer");
            check(ypea.internal.is_real(obj.hmcr, 0, 1), "hmcr must be in [0, 1]");
            check(ypea.internal.is_real(obj.par, 0, 1), "par must be in [0, 1]");
            check(ypea.internal.is_real(obj.fret_width, 0), "fret_width must be nonnegative");
            check(ypea.internal.is_real(obj.fret_width_damp, 0) && obj.fret_width_damp > 0, ...
                "fret_width_damp must be positive");
        end
    end

    methods (Access = protected)
        function init_defaults(obj)
            obj.pop_size = 10;
        end

        function initialize(obj)
            obj.pop = obj.sorted(obj.initial_population());
            obj.bandwidth = obj.fret_width;
        end

        function iterate(obj)
            n = obj.new_count;
            d = obj.dim;
            X = obj.rng.random(n, d);
            use_memory = obj.rng.random(n, d) < obj.hmcr;
            members = obj.rng.index(length(obj.pop), n, d);
            memory = obj.pop.X(sub2ind(size(obj.pop.X), members, repmat(1:d, n, 1)));
            X(use_memory) = memory(use_memory);
            adjust = use_memory & (obj.rng.random(n, d) < obj.par);
            shift = zeros(n, d);
            shift(adjust) = obj.bandwidth * obj.rng.uniform(-1, 1, nnz(adjust), 1);
            X = X + shift;
            merged = obj.sorted(ypea.Population.concat(obj.pop, obj.evaluate(X)));
            obj.pop = merged.rows(1:min(obj.pop_size, length(merged)));
            obj.bandwidth = obj.bandwidth * obj.fret_width_damp;
        end
    end
end
