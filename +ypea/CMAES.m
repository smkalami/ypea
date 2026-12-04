classdef CMAES < ypea.internal.CMAESCore
    %CMAES Covariance Matrix Adaptation Evolution Strategy (CMA-ES).
    %   CMA-ES learns the shape of its search distribution, which makes it
    %   strong on smooth, badly scaled or rotated continuous problems with
    %   small or medium budgets. This version has rank-mu and rank-one
    %   updates and cumulative step size adaptation.
    %
    %   Settings
    %   pop_size  Number of samples per iteration (lambda). Empty (the
    %             default) gives the standard 4 + floor(3 ln n), where n is
    %             the number of codes.
    %   mu        Number of parents. Empty (the default) gives
    %             floor(pop_size / 2).
    %   sigma0    Initial step size, in code units (the search space is
    %             [0, 1] per code). Default 0.3.
    %   x0        One starting solution (any form x0 accepts), used as the
    %             initial mean. Empty (the default) draws it at random.
    %   and the common settings of ypea.Algorithm.
    %
    %   Samples that leave [0, 1] are reflected back at the bounds, and the
    %   reflected points are used both for evaluation and for the update. The
    %   default population size, weights and learning rates follow Table 1
    %   of the tutorial, with positive weights only (no active CMA). The step
    %   size is capped at 1, the width of the search space.
    %
    %   Reference: N. Hansen, "The CMA Evolution Strategy: A Tutorial",
    %   arXiv:1604.00772 (2016).

    properties (Constant)
        name = "Covariance Matrix Adaptation Evolution Strategy"
        short_name = "CMA-ES"
    end

    methods
        function obj = CMAES(varargin)
            obj@ypea.internal.CMAESCore(varargin{:});
        end
    end
end
