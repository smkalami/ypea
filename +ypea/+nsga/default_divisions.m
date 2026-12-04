function p = default_divisions(m)
%DEFAULT_DIVISIONS Default divisions of the NSGA-III reference points for m objectives.
%   One number for one layer, or [boundary, inside] for two layers. The
%   paper's Table I for 3, 5, 8, 10 and 15 objectives, ypea's choice for
%   the others.
if m <= 5
    table = [NaN, 99, 12, 8, 6];
    p = table(m);
elseif m <= 10
    p = [3 2];
else
    p = [2 1];
end
end
