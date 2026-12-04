function s = derive_seed(base, run_index)
%DERIVE_SEED The seed of run run_index of an experiment with base seed base.
%   s = ypea.derive_seed(base, run_index) gives the same number as Python's
%   ypea.derive_seed and YPEA Studio: Philox2x32-10 with key base on the
%   counter (run_index, 2^32 - 1). base and run_index are integers from 0 to
%   2^32 - 1, and so is s. MATLAB runs draw from MATLAB's own generator, so
%   a run with this seed does not repeat Python's or Studio's draws.
key = to_uint32(base, "base");
c0 = to_uint32(run_index, "run_index");
c1 = uint64(4294967295);
M = uint64(hex2dec('D256D193'));
W = uint64(hex2dec('9E3779B9'));
low = uint64(4294967295);
for r = 1:10
    if r > 1
        key = bitand(key + W, low);
    end
    prod = M * c0;  % below 2^64, so exact
    hi = bitshift(prod, -32);
    c0_new = bitxor(bitxor(hi, key), c1);
    c1 = bitand(prod, low);
    c0 = c0_new;
end
s = double(c0);
end

function v = to_uint32(x, name)
if ~(isnumeric(x) && isscalar(x) && x == round(x) && x >= 0 && x <= 4294967295)
    error("ypea:seed", "%s must be an integer from 0 to 4294967295.", name);
end
v = uint64(x);
end
