function idx = crowded_tournament(rng, rank, crowd, n)
%CROWDED_TOURNAMENT Winners of n binary tournaments by the crowded comparison of Deb et al. (2002).
%   idx = ypea.nsga.crowded_tournament(rng, rank, crowd, n) returns n
%   indices (a column). The lower front wins, then the larger crowding
%   distance. A full tie is decided by a fair coin. The competitors are
%   drawn with replacement.
rank = rank(:);
crowd = crowd(:);
a = rng.index(numel(rank), n, 1);
b = rng.index(numel(rank), n, 1);
coin = rng.random(n, 1) < 0.5;
tie = (rank(a) == rank(b)) & (crowd(a) == crowd(b));
a_wins = (rank(a) < rank(b)) | ((rank(a) == rank(b)) & (crowd(a) > crowd(b))) | (tie & coin);
idx = b;
idx(a_wins) = a(a_wins);
end
