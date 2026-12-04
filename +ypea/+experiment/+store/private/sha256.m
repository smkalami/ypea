function d = sha256(text)
% SHA-256 (FIPS 180-4) of the UTF-8 bytes of text, as a uint8 row of 32 bytes. Written in
% plain arithmetic because MATLAB may run without Java and has no hash function of its own.
msg = double(unicode2native(char(string(text)), "UTF-8"));
n = numel(msg);
pad = mod(55 - n, 64);
bits = n * 8;
len = zeros(1, 8);
for i = 8:-1:1
    len(i) = mod(bits, 256);
    bits = floor(bits / 256);
end
msg = [msg, 128, zeros(1, pad), len];
K = hex2dec(["428a2f98" "71374491" "b5c0fbcf" "e9b5dba5" "3956c25b" "59f111f1" "923f82a4" "ab1c5ed5" ...
    "d807aa98" "12835b01" "243185be" "550c7dc3" "72be5d74" "80deb1fe" "9bdc06a7" "c19bf174" ...
    "e49b69c1" "efbe4786" "0fc19dc6" "240ca1cc" "2de92c6f" "4a7484aa" "5cb0a9dc" "76f988da" ...
    "983e5152" "a831c66d" "b00327c8" "bf597fc7" "c6e00bf3" "d5a79147" "06ca6351" "14292967" ...
    "27b70a85" "2e1b2138" "4d2c6dfc" "53380d13" "650a7354" "766a0abb" "81c2c92e" "92722c85" ...
    "a2bfe8a1" "a81a664b" "c24b8b70" "c76c51a3" "d192e819" "d6990624" "f40e3585" "106aa070" ...
    "19a4c116" "1e376c08" "2748774c" "34b0bcb5" "391c0cb3" "4ed8aa4a" "5b9cca4f" "682e6ff3" ...
    "748f82ee" "78a5636f" "84c87814" "8cc70208" "90befffa" "a4506ceb" "bef9a3f7" "c67178f2"]);
H = hex2dec(["6a09e667" "bb67ae85" "3c6ef372" "a54ff53a" "510e527f" "9b05688c" "1f83d9ab" "5be0cd19"]);
K = uint32(K);
H = uint32(H);
for b = 1:numel(msg) / 64
    block = msg((b - 1) * 64 + 1:b * 64);
    w = zeros(1, 64, "uint32");
    for t = 1:16
        w(t) = uint32(block(4 * t - 3) * 16777216 + block(4 * t - 2) * 65536 + block(4 * t - 1) * 256 + block(4 * t));
    end
    for t = 17:64
        s0 = bitxor(bitxor(rotr(w(t - 15), 7), rotr(w(t - 15), 18)), bitshift(w(t - 15), -3));
        s1 = bitxor(bitxor(rotr(w(t - 2), 17), rotr(w(t - 2), 19)), bitshift(w(t - 2), -10));
        w(t) = add(w(t - 16), s0, w(t - 7), s1);
    end
    v = H;
    for t = 1:64
        S1 = bitxor(bitxor(rotr(v(5), 6), rotr(v(5), 11)), rotr(v(5), 25));
        ch = bitxor(bitand(v(5), v(6)), bitand(bitcmp(v(5)), v(7)));
        t1 = add(v(8), S1, ch, K(t), w(t));
        S0 = bitxor(bitxor(rotr(v(1), 2), rotr(v(1), 13)), rotr(v(1), 22));
        maj = bitxor(bitxor(bitand(v(1), v(2)), bitand(v(1), v(3))), bitand(v(2), v(3)));
        t2 = add(S0, maj);
        v = [add(t1, t2), v(1:3), add(v(4), t1), v(5:7)];
    end
    for i = 1:8
        H(i) = add(H(i), v(i));
    end
end
d = zeros(1, 32, "uint8");
for i = 1:8
    x = double(H(i));
    d(4 * i - 3:4 * i) = uint8([floor(x / 16777216), mod(floor(x / 65536), 256), mod(floor(x / 256), 256), mod(x, 256)]);
end
end

function r = rotr(x, n)
r = bitor(bitshift(x, -n), bitshift(x, 32 - n));
end

function s = add(varargin)
% sum modulo 2^32
total = 0;
for i = 1:nargin
    total = total + double(varargin{i});
end
s = uint32(mod(total, 4294967296));
end
