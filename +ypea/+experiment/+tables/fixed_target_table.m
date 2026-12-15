function t = fixed_target_table(hits, spent, labels, problems, targets, metric, fmt)
%FIXED_TARGET_TABLE Runs that reached a target, and the expected running time.
%   t = ypea.experiment.tables.fixed_target_table(hits, spent, labels, problems, targets, metric="error", fmt="%.4g")
%   hits{i, j} holds the evaluations each run of labels(j) needed to reach
%   targets(i) on problems(i) (Inf when never), spent{i, j} the evaluations
%   each run used. Two rows per problem: the number of runs that reached the
%   target, and the ERT (ypea.experiment.tables.expected_running_time), with
%   the lowest in bold. t.data holds problems, labels, targets, success and
%   ert (one row per problem, one column per algorithm) and evals (hits).
if nargin < 6 || isempty(metric)
    metric = "error";
end
if nargin < 7 || isempty(fmt)
    fmt = "%.4g";
end
fmt = string(fmt);
if ~startsWith(fmt, "%")
    fmt = "%" + fmt;  % Python's ".4g" also works
end
labels = string(labels(:)');
problems = string(problems(:)');
targets = double(targets(:)');
np = numel(problems);
na = numel(labels);
success = zeros(np, na);
ert = inf(np, na);
rows = {};
groups = [];
for i = 1:np
    groups(end + 1) = numel(rows) + 1; %#ok<AGROW>
    for j = 1:na
        success(i, j) = sum(isfinite(hits{i, j}));
        if ~isempty(hits{i, j})
            ert(i, j) = ypea.experiment.tables.expected_running_time(hits{i, j}, spent{i, j});
        end
    end
    best = min(ert(i, :));
    row = [cell_(problems(i)), cell_("Success")];
    for j = 1:na
        row(end + 1) = cell_(sprintf("%d of %d", success(i, j), numel(hits{i, j}))); %#ok<AGROW>
    end
    rows{end + 1} = row; %#ok<AGROW>
    row = [cell_(""), cell_("ERT")];
    for j = 1:na
        if isfinite(ert(i, j))
            row(end + 1) = cell_(sprintf(fmt, ert(i, j)), isfinite(best) && ert(i, j) == best); %#ok<AGROW>
        else
            row(end + 1) = cell_("n/a"); %#ok<AGROW>
        end
    end
    rows{end + 1} = row; %#ok<AGROW>
end
if numel(unique(targets)) == 1
    of_which = sprintf(" of %g", targets(1));
else
    of_which = " of each problem";
end
notes = ["Success: the runs that reached the target " + string(metric) + of_which + ".", ...
    "ERT: the expected running time, the evaluations of all runs divided by the number of runs that " + ...
    "reached the target (Auger and Hansen 2005). Lower is better, and n/a means that no run reached it."];
data = struct("problems", problems, "labels", labels, "targets", targets, "success", success, "ert", ert, ...
    "evals", {hits});
t = ypea.experiment.Table(["Problem", "Statistic", labels], rows, groups, notes, data);
end

function c = cell_(text, bold)
if nargin < 2
    bold = false;
end
c = struct("text", string(text), "bold", logical(bold), "mark", "");
end
