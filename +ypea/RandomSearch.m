classdef RandomSearch < ypea.Algorithm
    %RANDOMSEARCH Pure random search: every iteration samples pop_size new points uniformly.
    %   A baseline for comparisons. The result keeps the best solution found.
    %
    %   Settings: pop_size (points per iteration, default 100), max_archive
    %   (with several objectives, the largest size of the front, default
    %   empty for no limit), and the common settings of ypea.Algorithm.
    %
    %   Example:
    %       result = ypea.RandomSearch(max_nfe=5000).solve(problem, seed=1);

    properties (Constant)
        name = "Random Search"
        short_name = "RS"
    end

    properties
        max_archive = []
    end

    methods
        function obj = RandomSearch(varargin)
            obj@ypea.Algorithm(varargin{:});
            obj.objectives = "both";
        end
    end

    methods (Access = protected)
        function initialize(obj)
            obj.pop = obj.initial_population();
        end

        function iterate(obj)
            obj.pop = obj.random_population();
        end
    end
end
