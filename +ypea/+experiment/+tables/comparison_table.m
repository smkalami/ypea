function t = comparison_table(samples, labels, problems, smaller, varargin)
%COMPARISON_TABLE Build the comparison table of an experiment.
%   t = ypea.experiment.tables.comparison_table(samples, labels, problems, smaller, ...
%       stat="mean", stats=["mean" "std" "best" "worst" "median"], test="wilcoxon", ...
%       baseline="", alpha=0.05, fmt="%.3e", metric="error")
%   samples{i, j} holds the run values of algorithm labels(j) on problems(i).
%   smaller(i) is true when smaller values are better on problems(i). The
%   control of the tests is baseline, or the algorithm with the best Friedman
%   rank when baseline is empty. test="" skips the rank sum test. Returns a
%   ypea.experiment.Table.
o = ypea.internal.parse_args(varargin, strings(1, 0), struct("stat", "mean", ...
    "stats", ["mean", "std", "best", "worst", "median"], "test", "wilcoxon", "baseline", "", ...
    "alpha", 0.05, "fmt", "%.3e", "metric", "error"), "comparison_table");
all_stats = ["mean", "std", "best", "worst", "median"];
names = ["Mean", "Std", "Best", "Worst", "Median"];
labels = string(labels(:)');
problems = string(problems(:)');
stat = string(o.stat);
stats = string(o.stats(:)');
test = string(o.test);
if isempty(test) || test == "none"
    test = "";
end
baseline = string(o.baseline);
if isempty(baseline)
    baseline = "";
end
fmt = string(o.fmt);
if ~startsWith(fmt, "%")
    fmt = "%" + fmt;  % Python's ".3e" also works
end
if ~any(all_stats == stat) || ~all(ismember(stats, all_stats))
    error("ypea:settings", "stat must be one of %s.", strjoin(all_stats, ", "));
end
if ~any(test == ["wilcoxon", ""])
    error("ypea:settings", "test must be ""wilcoxon"" or """".");
end
if baseline ~= "" && ~any(labels == baseline)
    error("ypea:settings", "baseline ""%s"" is not one of %s.", baseline, strjoin(labels, ", "));
end
np = numel(problems);
na = numel(labels);
desc = cell(np, na);
keys = zeros(np, na);
for i = 1:np
    for j = 1:na
        desc{i, j} = ypea.experiment.tables.describe(samples{i, j}, smaller(i));
        keys(i, j) = desc{i, j}.(stat) * (2 * smaller(i) - 1);  % maximization becomes minimization
        if desc{i, j}.feasible < desc{i, j}.runs
            keys(i, j) = Inf;  % a run that found no feasible solution: last on this problem
        end
    end
end
fr = ypea.experiment.stats.friedman(keys);
[~, best_ranked] = min(fr.ranks);
if baseline == ""
    ci = best_ranked;
else
    ci = find(labels == baseline, 1);
end
control = labels(ci);
marks = strings(np, na);
if test ~= ""
    for i = 1:np
        for j = 1:na
            if j ~= ci && ~isempty(samples{i, j}) && ~isempty(samples{i, ci})
                marks(i, j) = ypea.experiment.stats.rank_sum(samples{i, j}, samples{i, ci}, o.alpha, smaller(i));
            end
        end
    end
end
rows = {};
groups = [];
for i = 1:np
    groups(end + 1) = numel(rows) + 1; %#ok<AGROW>
    for s = stats
        vals = cellfun(@(d) d.(s), desc(i, :));
        key = vals;
        if ~smaller(i)
            key = -vals;
        end
        win = [];
        if s ~= "std" && any(isfinite(key))
            win = min(key(~isnan(key)));
        end
        if s == stats(1)
            first = problems(i);
        else
            first = "";
        end
        row = [cell_(first), cell_(names(all_stats == s))];
        for j = 1:na
            mark = "";
            if s == stat
                mark = marks(i, j);
            end
            row(end + 1) = cell_(num(vals(j), fmt), ~isempty(win) && key(j) == win, mark); %#ok<AGROW>
        end
        rows{end + 1} = row; %#ok<AGROW>
    end
    feasible = cellfun(@(d) d.feasible, desc(i, :));
    runs = cellfun(@(d) d.runs, desc(i, :));
    if any(feasible < runs)
        row = [cell_(""), cell_("Feasible")];
        for j = 1:na
            row(end + 1) = cell_(sprintf("%d of %d", feasible(j), runs(j))); %#ok<AGROW>
        end
        rows{end + 1} = row; %#ok<AGROW>
    end
end
notes = strings(1, 0);
groups(end + 1) = numel(rows) + 1;
minus = string(char(8722));
if any(marks(:) ~= "")
    row = [cell_("+/=/" + minus), cell_("vs " + control)];
    for j = 1:na
        if j == ci
            row(end + 1) = cell_("control"); %#ok<AGROW>
        else
            counts = [sum(marks(:, j) == "+"), sum(marks(:, j) == "="), sum(marks(:, j) == "-")];
            row(end + 1) = cell_(strjoin(string(counts), "/")); %#ok<AGROW>
        end
    end
    rows{end + 1} = row;
    notes(end + 1) = sprintf("Wilcoxon rank sum test against %s at alpha = %g: + better, = no " + ...
        "significant difference, %s worse.", control, o.alpha, minus);
end
ph = [];
if na > 1
    ph = ypea.experiment.stats.posthoc(fr.ranks, fr.n, ci);
end
row = [cell_("Friedman"), cell_("Avg. rank")];
for j = 1:na
    row(end + 1) = cell_(sprintf("%.2f", fr.ranks(j)), fr.ranks(j) == min(fr.ranks)); %#ok<AGROW>
end
rows{end + 1} = row;
if ~isempty(ph) && fr.n > 1
    row = [cell_(""), cell_("Holm APV")];
    for j = 1:na
        if j == ci
            row(end + 1) = cell_("control"); %#ok<AGROW>
        else
            row(end + 1) = cell_(sprintf("%.3g", ph.holm(j))); %#ok<AGROW>
        end
    end
    rows{end + 1} = row;
end
if ~isempty(fr.p)
    idd = "";
    if isfinite(fr.f)
        idd = sprintf(" Iman and Davenport: F = %.4g, p = %.3g.", fr.f, fr.p_f);
    end
    notes(end + 1) = sprintf("Friedman test on the %s %s over %d problems: chi2 = %.4g, p = %.3g.%s Post " + ...
        "hoc z test against %s with Holm adjusted p values (Derrac et al. 2011).", stat, string(o.metric), fr.n, ...
        fr.chi2, fr.p, idd, control);
    if fr.n < 10  % the chi-square approximation needs enough problems
        notes(end + 1) = sprintf("With %d problems, the p values of the Friedman test are rough: use about 10 " + ...
            "problems or more for a ranking.", fr.n);
    end
end
data = struct("describe", {desc}, "marks", marks, "friedman", fr, "posthoc", ph, "control", control, ...
    "labels", labels, "problems", problems);
t = ypea.experiment.Table(["Problem", "Statistic", labels], rows, groups, notes, data);
end

function c = cell_(text, bold, mark)
% one table cell
if nargin < 2
    bold = false;
end
if nargin < 3
    mark = "";
end
c = struct("text", string(text), "bold", logical(bold), "mark", string(mark));
end

function s = num(x, fmt)
if isempty(x) || ~isfinite(x)
    s = "n/a";
else
    s = string(sprintf(fmt, x));
end
end
