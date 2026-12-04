classdef Rng < handle
    %RNG The random number generator of a run.
    %   ypea.Rng(seed) wraps its own RandStream (Mersenne Twister), so a run
    %   never uses or changes MATLAB's global generator. seed is an integer
    %   from 0 to 2^32 - 1, or empty for a seed from the clock.
    %
    %   Algorithms draw only through these methods, the same eight that the
    %   Python version uses, plus index. Sizes follow MATLAB: random(n) is
    %   n x 1, random(r, c) is r x c. choice, permutation and index return
    %   1-based indices.

    properties (SetAccess = private)
        seed    % the seed given, or [] when the clock was used
        stream  % the RandStream
    end

    methods
        function obj = Rng(seed)
            if nargin < 1 || isempty(seed)
                obj.seed = [];
                obj.stream = RandStream("mt19937ar", "Seed", "shuffle");
            else
                if ~(isnumeric(seed) && isscalar(seed) && seed == round(seed) && seed >= 0 && seed < 2^32)
                    error("ypea:seed", "seed must be an integer from 0 to 4294967295, or empty.");
                end
                obj.seed = double(seed);
                obj.stream = RandStream("mt19937ar", "Seed", obj.seed);
            end
        end

        function u = random(obj, varargin)
            %RANDOM Uniform numbers in [0, 1).
            u = rand(obj.stream, ypea.Rng.size_of(varargin));
        end

        function u = uniform(obj, low, high, varargin)
            %UNIFORM Uniform numbers in [low, high). low and high may be arrays of the result size.
            if isempty(varargin)
                sz = size(low + high);
            else
                sz = ypea.Rng.size_of(varargin);
            end
            u = low + (high - low) .* rand(obj.stream, sz);
        end

        function k = integers(obj, low, high, varargin)
            %INTEGERS Integers in [low, high), each equally likely (as in Python).
            k = low + floor(rand(obj.stream, ypea.Rng.size_of(varargin)) .* (high - low));
        end

        function z = standard_normal(obj, varargin)
            z = randn(obj.stream, ypea.Rng.size_of(varargin));
        end

        function z = standard_cauchy(obj, varargin)
            z = tan(pi * (rand(obj.stream, ypea.Rng.size_of(varargin)) - 0.5));
        end

        function k = geometric(obj, p, varargin)
            %GEOMETRIC Number of trials up to the first success, from 1.
            u = rand(obj.stream, ypea.Rng.size_of(varargin));
            if p >= 1
                k = ones(size(u));
            else
                k = floor(log1p(-u) ./ log1p(-p)) + 1;
            end
        end

        function k = choice(obj, n, sz, p)
            %CHOICE Indices from 1 to n, with replacement, uniform or with probabilities p.
            if nargin < 3 || isempty(sz)
                sz = [1 1];
            end
            if nargin < 4 || isempty(p)
                k = obj.index(n, sz);
                return
            end
            cdf = cumsum(double(p(:)'));
            u = rand(obj.stream, ypea.Rng.size_of({sz}));
            k = zeros(size(u));
            for j = 1:numel(u)
                k(j) = min(sum(cdf <= u(j)) + 1, n);
            end
        end

        function k = permutation(obj, n)
            %PERMUTATION A random permutation of 1..n, as a row.
            k = randperm(obj.stream, n);
        end

        function k = index(obj, n, varargin)
            %INDEX Random indices from 1 to n.
            k = randi(obj.stream, n, ypea.Rng.size_of(varargin));
        end
    end

    methods (Static, Access = private)
        function sz = size_of(args)
            if isempty(args)
                sz = [1 1];
            elseif isscalar(args) && isscalar(args{1})
                sz = [args{1}, 1];
            elseif isscalar(args)
                sz = args{1};
            else
                sz = [args{:}];
            end
        end
    end
end
