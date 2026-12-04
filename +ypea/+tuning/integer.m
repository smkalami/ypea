function p = integer(low, high, varargin)
%INTEGER A tunable integer setting from low to high, both included.
%   p = ypea.tuning.integer(low, high, log=false, valid=[-Inf Inf])
%   log samples on a log scale (needs low > 0). valid is the range the
%   algorithm accepts, for documentation and checks.
o = ypea.internal.parse_args(varargin, "log", struct("log", false, "valid", [-Inf, Inf]), "ypea.tuning.integer");
p = ypea.tuning.Param("int", round(double(low)), round(double(high)), o.log, {}, o.valid);
end
