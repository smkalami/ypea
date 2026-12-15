function ert = expected_running_time(hits, spent)
%EXPECTED_RUNNING_TIME The expected running time (ERT) to reach a target.
%   ert = ypea.experiment.tables.expected_running_time(hits, spent)
%   hits holds the evaluations each run needed to reach the target (Inf when
%   it never did), spent the evaluations each run used. ERT is the evaluations
%   of all runs (up to the target for a run that reached it, the whole run
%   otherwise) divided by the number of runs that reached it. Inf when none did.
hits = double(hits(:));
spent = double(spent(:));
ok = isfinite(hits);
if any(ok)
    ert = (sum(hits(ok)) + sum(spent(~ok))) / sum(ok);
else
    ert = Inf;
end
end
