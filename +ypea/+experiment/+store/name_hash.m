function h = name_hash(name)
%NAME_HASH A stable 32-bit number for a name: the first 4 bytes of its SHA-256, little endian.
%   The same number as Python's ypea.experiment.store.name_hash.
d = sha256(name);
h = double(d(1)) + 256 * double(d(2)) + 65536 * double(d(3)) + 16777216 * double(d(4));
end
