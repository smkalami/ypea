classdef MultiParts
    %MULTIPARTS Shared pieces of the ZDT, DTLZ and WFG benchmarks and their Pareto fronts.
    %   Every array has one point per row. Used by the functions in
    %   ypea.benchmarks (zdt1 to wfg9, pareto_front).

    methods (Static)
        function h = shape(p, a, b)
            % objectives h_1..h_M of the product shapes from the M - 1 parameters p (n x (M - 1)):
            % h_1 = prod a(p_i), h_m = prod_{i <= M - m} a(p_i) b(p_{M - m + 1}), h_M = b(p_1)
            one = ones(size(p, 1), 1);
            head = fliplr(cumprod([one, a(p)], 2));
            tail = [one, fliplr(b(p))];
            h = head .* tail;
        end

        function h = cos_sin(theta)
            h = ypea.internal.MultiParts.shape(theta, @cos, @sin);
        end

        function h = linear(p)
            h = ypea.internal.MultiParts.shape(p, @(q) q, @(q) 1 - q);
        end

        function h = convex(p)
            h = ypea.internal.MultiParts.shape(p, @(q) 1 - cos(q * pi / 2), @(q) 1 - sin(q * pi / 2));
        end

        function h = concave(p)
            h = ypea.internal.MultiParts.shape(p, @(q) sin(q * pi / 2), @(q) cos(q * pi / 2));
        end

        function h = convex_mixed(p)
            h = ypea.internal.MultiParts.convex(p);
            p1 = p(:, 1);
            h(:, end) = 1 - p1 - cos(10 * pi * p1 + pi / 2) / (10 * pi);
        end

        function h = convex_disc(p)
            h = ypea.internal.MultiParts.convex(p);
            p1 = p(:, 1);
            h(:, end) = 1 - p1 .* cos(5 * pi * p1) .^ 2;
        end

        function t = dtlz7_t(f)
            t = f / 2 .* (1 + sin(3 * pi * f));
        end

        function [xp, xm] = dtlz_split(x, m)
            if m < 2 || size(x, 2) < m
                error("ypea:benchmark", "DTLZ needs m >= 2 and d >= m, got m=%d, d=%d.", m, size(x, 2));
            end
            xp = x(:, 1:m - 1);
            xm = x(:, m:end);
        end

        function g = g_rastrigin(xm)
            g = 100 * (size(xm, 2) + sum((xm - 0.5) .^ 2 - cos(20 * pi * (xm - 0.5)), 2));
        end

        function g = g_sphere(xm)
            g = sum((xm - 0.5) .^ 2, 2);
        end

        function theta = dtlz5_angles(xp, g)
            theta = pi ./ (4 * (1 + g)) .* (1 + 2 * g .* xp);
            theta(:, 1) = xp(:, 1) * pi / 2;
        end

        function [y, k] = wfg_split(x, m, k, even)
            d = size(x, 2);
            if isempty(k)
                k = 2 * (m - 1);
            end
            if m < 2 || k < 1 || mod(k, m - 1) ~= 0 || d <= k
                error("ypea:benchmark", "WFG needs m >= 2, k a multiple of m - 1 and d > k, got m=%d, k=%d, d=%d.", ...
                    m, k, d);
            end
            if nargin >= 4 && even && mod(d - k, 2) ~= 0
                error("ypea:benchmark", "WFG2 and WFG3 need an even number of distance parameters d - k.");
            end
            y = x ./ (2 * (1:d));
        end

        function t = s_linear(y, a)
            if nargin < 2
                a = 0.35;
            end
            t = abs(y - a) ./ abs(floor(a - y) + a);
            % rounding leaves about 1e-16 at the optimum y = a (x_i = 0.7 i), and the bias y^0.02 of
            % WFG1 turns that into 0.48, so values below 1e-12 count as 0
            t(t < 1e-12) = 0;
        end

        function t = s_decept(y, a, b, c)
            if nargin < 2
                a = 0.35;
                b = 0.001;
                c = 0.05;
            end
            t1 = floor(y - a + b) * (1 - c + (a - b) / b) / (a - b);
            t2 = floor(a + b - y) * (1 - c + (1 - a - b) / b) / (1 - a - b);
            t = 1 + (abs(y - a) - b) .* (t1 + t2 + 1 / b);
        end

        function t = s_multi(y, a, b, c)
            t = abs(y - c) ./ (2 * (floor(c - y) + c));
            t = (1 + cos((4 * a + 2) * pi * (0.5 - t)) + 4 * b * t .^ 2) / (b + 2);
        end

        function out = b_flat(y)
            a = 0.8;
            b = 0.75;
            c = 0.85;
            out = a + min(0, floor(y - b)) * a .* (b - y) / b - min(0, floor(c - y)) * (1 - a) .* (y - c) / (1 - c);
            out = min(max(out, 0), 1);  % rounding can leave -2e-16 at y = 0, and the next step takes a power
        end

        function out = b_param(y, u)
            a = 0.98 / 49.98;
            b = 0.02;
            c = 50.0;
            out = y .^ (b + (c - b) * (a - (1 - 2 * u) .* abs(floor(0.5 - u) + a)));
        end

        function r = mean_after(y)
            % mean of y_{i+1}..y_n for i = 1..n-1 (the last variable has none)
            n = size(y, 2);
            rest = fliplr(cumsum(fliplr(y), 2));
            r = rest(:, 2:end) ./ (n - 1:-1:1);
        end

        function r = mean_before(y, k)
            % mean of y_1..y_{i-1} for i = k + 1..n
            n = size(y, 2);
            before = cumsum(y, 2);
            r = before(:, k:n - 1) ./ (k:n - 1);
        end

        function r = r_sum(y, w)
            r = sum(y .* w, 2) / sum(w);
        end

        function r = r_nonsep(y, a)
            n = size(y, 2);
            total = sum(y, 2);
            for k = 1:a - 1
                total = total + sum(abs(y - circshift(y, -k, 2)), 2);
            end
            ca = ceil(a / 2);
            r = total / (n / a * ca * (1 + 2 * a - 2 * ca));
        end

        function r = nonsep_groups(t)
            r = ypea.internal.MultiParts.r_nonsep(t, size(t, 2));
        end

        function r = mean_pairs(y)
            % WFG2 and WFG3 distance reduction: r_nonsep over consecutive pairs, then the mean
            pairs = size(y, 2) / 2;
            r = zeros(size(y, 1), pairs);
            for i = 1:pairs
                r(:, i) = ypea.internal.MultiParts.r_nonsep(y(:, 2 * i - 1:2 * i), 2);
            end
            r = mean(r, 2);
        end

        function t = reduce(y, m, k, pos, dist)
            % the k position parameters reduced to m - 1 values, the rest to one distance value
            g = k / (m - 1);
            t = zeros(size(y, 1), m);
            for i = 1:m - 1
                t(:, i) = pos(y(:, (i - 1) * g + 1:i * g));
            end
            t(:, m) = dist(y(:, k + 1:end));
        end

        function f = wfg_f(t, degenerate, shape)
            % objectives from the reduced values t (n x m), with D = 1 and S_m = 2 m
            m = size(t, 2);
            xm = t(:, end);
            a = ones(1, m - 1);
            if degenerate
                a(2:end) = 0;
            end
            p = max(xm, a) .* (t(:, 1:end - 1) - 0.5) + 0.5;
            f = xm + 2 * (1:m) .* shape(p);
        end

        function f = concave_wfg(y, m, k, pos, dist)
            if nargin < 4
                pos = @(q) mean(q, 2);
                dist = @(q) mean(q, 2);
            end
            t = ypea.internal.MultiParts.reduce(y, m, k, pos, dist);
            f = ypea.internal.MultiParts.wfg_f(t, false, @ypea.internal.MultiParts.concave);
        end
    end
end
