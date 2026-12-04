function out = niching(k, pi_, dist, last, rho, rng)
%NICHING Niche preserving selection of NSGA-III (Deb and Jain 2014, Algorithm 4).
%   picked = ypea.nsga.niching(k, line, dist, last, rho, rng) picks k
%   members of the last front (last is its mask) one at a time. Each step
%   takes a reference point with the smallest niche count rho (a random one
%   of ties). If no member of the last front is associated with it, the
%   point is dropped for this generation. Otherwise, when its count is 0
%   the member closest to its line is taken, and else a random one.
%   Returns the indices of the picked members, in order, as a column.
rho = double(rho(:));
pi_ = pi_(:);
dist = dist(:);
active = true(numel(rho), 1);
free = logical(last(:));
out = zeros(0, 1);
while numel(out) < k
    jmin = find(active & (rho == min(rho(active))));
    j = jmin(rng.index(numel(jmin)));
    members = find(free & (pi_ == j));
    if isempty(members)
        active(j) = false;
        continue
    end
    if rho(j) == 0
        [~, m] = min(dist(members));
        s = members(m);
    else
        s = members(rng.index(numel(members)));
    end
    out(end + 1, 1) = s; %#ok<AGROW>
    free(s) = false;
    rho(j) = rho(j) + 1;
end
end
