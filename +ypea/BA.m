classdef BA < ypea.Algorithm
    %BA Bees Algorithm (Pham et al., 2005, 2006).
    %   Each solution is a site (a flower patch) visited by a scout bee. The
    %   sites are kept sorted from best to worst.
    %
    %   Standard variant (Pham et al.): the best selected_site_count sites are
    %   searched by recruited bees, elite_site_bee_count bees for each of the
    %   elite_site_count elite sites and selected_site_bee_count bees for each
    %   other selected site. Every recruited bee is drawn uniformly from the
    %   patch around its site, a box of half width r in every component (cut
    %   at the bounds). A site moves to its best recruited bee only if that
    %   bee is strictly better. All other sites are replaced by new random
    %   scouts.
    %
    %   Probabilistic variant: every site gets a rank-based score d with mean
    %   1, from about 1.58 for the best site to about 0.58 for the worst. A
    %   site is abandoned for a new random scout with probability 0.6 if
    %   d < 0.9, 0.2 if 0.9 <= d < 0.95, 0.05 if 0.95 <= d < 1.15 and 0
    %   otherwise. A site that is kept gets ceil(d * recruited_bee_count)
    %   recruited bees, and each of them changes one random component of the
    %   site by r * U(-1, 1).
    %
    %   Settings
    %   pop_size                 Number of scout bees, which is also the number
    %                            of sites (default 100).
    %   variant                  "standard" (default) or "probabilistic".
    %   selected_site_ratio      Selected sites as a fraction of the scout bees
    %                            (standard variant, default 0.5).
    %   selected_site_bee_ratio  Bees per selected site as a fraction of the
    %                            scout bees (standard variant, default 0.1).
    %   elite_site_ratio         Elite sites as a fraction of the selected sites
    %                            (standard variant, default 0.4).
    %   elite_site_bee_ratio     Bees per elite site as a multiple of the bees
    %                            per selected site (standard variant, default 2).
    %   recruited_bee_ratio      Base number of recruited bees as a fraction of
    %                            the scout bees (probabilistic variant, default 0.1).
    %   dance_radius             Initial neighborhood size r, in code units
    %                            (default 0.1).
    %   dance_radius_damp        r is multiplied by this after every iteration
    %                            (default 0.99).
    %   neighborhood             How a recruited bee leaves its site in the
    %                            standard variant. "patch" (default, the paper)
    %                            draws every component uniformly from the box of
    %                            half width r. "component" changes one random
    %                            component by r * U(-1, 1), which works much
    %                            better on problems with many components.
    %   And the common settings of ypea.Algorithm.
    %
    %   Each site gets at least one bee, so small populations still search
    %   their sites. The counts (selected_site_count and the others) are
    %   properties computed from the settings, with halves rounded up.
    %
    %   The papers have no probabilistic variant and no rule for shrinking r.
    %   The probabilistic variant and its rejection thresholds are the
    %   original toolbox author's own design. Their fewer selected sites and
    %   smaller patch are an alternative, and the defaults were chosen on
    %   benchmark tests.
    %
    %   References: Pham, Ghanbarzadeh, Koc, Otri, Rahim and Zaidi (2005), Bee
    %   Algorithm: a novel approach to function optimisation, Technical Note
    %   MEC 0501, Manufacturing Engineering Centre, Cardiff University.
    %   Pham, Ghanbarzadeh, Koc, Otri, Rahim and Zaidi (2006), The Bees
    %   Algorithm: a novel tool for complex optimisation problems, IPROMS 2006.

    properties (Constant)
        name = "Bees Algorithm"
        short_name = "BA"
    end

    properties
        variant = "standard"
        selected_site_ratio = 0.5
        selected_site_bee_ratio = 0.1
        elite_site_ratio = 0.4
        elite_site_bee_ratio = 2
        recruited_bee_ratio = 0.1
        dance_radius = 0.1
        dance_radius_damp = 0.99
        neighborhood = "patch"
    end

    properties (Dependent)
        scout_bee_count
        selected_site_count
        selected_site_bee_count
        elite_site_count
        elite_site_bee_count
        recruited_bee_count
    end

    properties (Access = protected, Transient)
        r = []
    end

    methods
        function obj = BA(varargin)
            obj@ypea.Algorithm(varargin{:});
        end

        function set.variant(obj, value)
            if (ischar(value) || isstring(value)) && isscalar(string(value))
                value = lower(string(value));
            end
            obj.variant = value;
        end

        function validate(obj)
            validate@ypea.Algorithm(obj);
            check = @ypea.internal.check;
            check(isstring(obj.variant) && isscalar(obj.variant) && any(obj.variant == ["standard", "probabilistic"]), ...
                "variant must be ""standard"" or ""probabilistic""");
            check(isscalar(string(obj.neighborhood)) && any(string(obj.neighborhood) == ["patch", "component"]), ...
                "neighborhood must be ""patch"" or ""component""");
            ratios = ["selected_site_ratio", "selected_site_bee_ratio", "elite_site_ratio", "recruited_bee_ratio"];
            for name = ratios
                v = obj.(name);
                check(ypea.internal.is_real(v, 0, 1) && v > 0, name + " must be in (0, 1]");
            end
            check(ypea.internal.is_real(obj.elite_site_bee_ratio, 0) && obj.elite_site_bee_ratio > 0, ...
                "elite_site_bee_ratio must be positive");
            check(ypea.internal.is_real(obj.dance_radius, 0), "dance_radius must be nonnegative");
            check(ypea.internal.is_real(obj.dance_radius_damp, 0) && obj.dance_radius_damp > 0, ...
                "dance_radius_damp must be positive");
        end

        % derived counts, halves rounded up

        function v = get.scout_bee_count(obj)
            v = obj.pop_size;
        end

        function v = get.selected_site_count(obj)
            v = floor(obj.selected_site_ratio * obj.scout_bee_count + 0.5);
        end

        function v = get.selected_site_bee_count(obj)
            v = max(1, floor(obj.selected_site_bee_ratio * obj.scout_bee_count + 0.5));  % at least one bee
        end

        function v = get.elite_site_count(obj)
            v = floor(obj.elite_site_ratio * obj.selected_site_count + 0.5);
        end

        function v = get.elite_site_bee_count(obj)
            v = floor(obj.elite_site_bee_ratio * obj.selected_site_bee_count + 0.5);
        end

        function v = get.recruited_bee_count(obj)
            v = max(1, floor(obj.recruited_bee_ratio * obj.scout_bee_count + 0.5));  % at least one bee
        end
    end

    methods (Access = protected)
        function initialize(obj)
            obj.pop = obj.sorted(obj.initial_population());
            obj.r = obj.dance_radius;
        end

        function iterate(obj)
            if obj.variant == "standard"
                m = obj.selected_site_count;
                e = obj.elite_site_count;
                counts = [repmat(obj.elite_site_bee_count, e, 1); repmat(obj.selected_site_bee_count, m - e, 1)];
                obj.recruit(counts, string(obj.neighborhood) == "patch");
                scouts = (m + 1:obj.scout_bee_count)';
            else
                d = length(obj.pop) * obj.selection_probs(obj.pop);
                reject_prob = zeros(size(d));
                reject_prob(d < 1.15) = 0.05;
                reject_prob(d < 0.95) = 0.2;
                reject_prob(d < 0.9) = 0.6;
                keep = obj.rng.random(numel(d), 1) >= reject_prob;
                counts = keep .* ceil(d * obj.recruited_bee_count);
                obj.recruit(counts, false);
                scouts = find(~keep);
            end
            if ~isempty(scouts)
                obj.pop = ypea.internal.set_rows(obj.pop, scouts, obj.random_population(numel(scouts)));
            end
            obj.pop = obj.sorted(obj.pop);
            obj.r = obj.r * obj.dance_radius_damp;
        end

        function recruit(obj, counts, patch)
            %RECRUIT Send counts(i) bees to site i and move each site to its best bee if that is strictly better.
            parents = repelem((1:numel(counts))', counts(:));
            if isempty(parents)
                return
            end
            X = obj.pop.X(parents, :);
            if patch
                X = X + obj.r * obj.rng.uniform(-1, 1, size(X));
            else
                N = size(X, 1);
                at = sub2ind(size(X), (1:N)', obj.rng.index(obj.dim, N, 1));
                X(at) = X(at) + obj.r * obj.rng.uniform(-1, 1, N, 1);
            end
            bees = obj.evaluate(X);
            order = obj.argsort(bees);
            [sites, first] = unique(parents(order), "first");
            best = bees.rows(order(first));
            win = obj.better(best, obj.pop.rows(sites));
            if any(win)
                obj.pop = ypea.internal.set_rows(obj.pop, sites(win), best.rows(win));
            end
        end
    end
end
