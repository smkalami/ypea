function p = real(low, high, varargin)
%REAL A tunable real setting from low to high.
%   p = ypea.tuning.real(low, high, log=false, valid=[-Inf Inf])
%   log samples on a log scale (needs low > 0). valid is the range the
%   algorithm accepts, for documentation and checks.
o = ypea.internal.parse_args(varargin, "log", struct("log", false, "valid", [-Inf, Inf]), "ypea.tuning.real");
p = ypea.tuning.Param("real", double(low), double(high), o.log, {}, o.valid);
end
