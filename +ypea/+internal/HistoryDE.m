classdef (Abstract) HistoryDE < ypea.internal.AdaptiveDE
    %HISTORYDE Success history memories M_F and M_CR of size H (SHADE and L-SHADE).

    properties (SetAccess = protected, Transient)
        m_f = []
        m_cr = []   % NaN is the terminal value of L-SHADE
        k = 0       % the next memory slot (1-based)
    end

    methods
        function obj = HistoryDE(varargin)
            obj@ypea.internal.AdaptiveDE(varargin{:});
        end
    end

    methods (Access = protected)
        function tf = lshade_cr(~)
            %LSHADE_CR True for the weighted Lehmer mean of CR and its terminal value (L-SHADE).
            tf = false;
        end

        function init_memory(obj)
            obj.m_f = repmat(0.5, obj.memory_size, 1);
            obj.m_cr = repmat(0.5, obj.memory_size, 1);
            obj.k = 1;
        end

        function [F, CR] = sample(obj, n)
            r = obj.rng.index(obj.memory_size, n, 1);
            m_cr_ = obj.m_cr(r);
            terminal = isnan(m_cr_);
            m_cr_(terminal) = 0;
            CR = obj.normal_cr(m_cr_);
            CR(terminal) = 0;
            F = obj.cauchy_f(obj.m_f(r));
        end

        function update_memory(obj, s_f, s_cr, w)
            j = obj.k;
            obj.m_f(j) = sum(w .* s_f .^ 2, 1) / sum(w .* s_f, 1);
            if ~obj.lshade_cr()
                obj.m_cr(j) = sum(w .* s_cr, 1);
            elseif isnan(obj.m_cr(j)) || max(s_cr, [], 1) == 0
                obj.m_cr(j) = NaN;
            elseif sum(w .* s_cr, 1) > 0  % zero when every success with CR > 0 has weight 0: keep the slot
                obj.m_cr(j) = sum(w .* s_cr .^ 2, 1) / sum(w .* s_cr, 1);
            end
            obj.k = mod(j, obj.memory_size) + 1;
        end

        function m = archive_size(obj, n)
            m = ypea.internal.round_even(obj.archive_rate * n);
        end
    end
end
