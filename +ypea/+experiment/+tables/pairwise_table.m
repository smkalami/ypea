function t = pairwise_table(samples, labels, smaller_is_better, alpha, title)
%PAIRWISE_TABLE All pairs of algorithms on one problem, a ypea.experiment.Table.
%   t = ypea.experiment.tables.pairwise_table(samples, labels, smaller_is_better=true, alpha=0.05, title="")
%   samples{j} holds the run values of labels(j). Algorithms without runs are
%   left out. Each row is one pair: the Wilcoxon rank sum p value, its Holm
%   adjusted p value over all pairs, the A12 effect size with its label, and
%   the better algorithm when the adjusted p value is below alpha. A note
%   gives the Kruskal-Wallis test over all algorithms. t.data holds kruskal,
%   pairs (a struct array with a, b, p, holm, a12, effect and better, which
%   is "" when there is no significant difference) and labels.
if nargin < 3 || isempty(smaller_is_better)
    smaller_is_better = true;
end
if nargin < 4 || isempty(alpha)
    alpha = 0.05;
end
if nargin < 5
    title = "";
end
labels = string(labels(:)');
keep = ~cellfun(@isempty, samples(:)');
labels = labels(keep);
samples = samples(keep);
if numel(labels) < 2
    error("ypea:settings", "a pairwise comparison needs two or more algorithms with runs");
end
kw = ypea.experiment.stats.kruskal(samples);
pairs = struct("a", {}, "b", {}, "p", {}, "holm", {}, "a12", {}, "effect", {}, "better", {});
for i = 1:numel(labels)
    for j = i + 1:numel(labels)
        [value, effect] = ypea.experiment.stats.a12(samples{i}, samples{j}, smaller_is_better);
        [~, p] = ypea.experiment.stats.rank_sum(samples{i}, samples{j}, alpha, smaller_is_better);
        pairs(end + 1) = struct("a", labels(i), "b", labels(j), "p", p, "holm", NaN, "a12", value, ...
            "effect", effect, "better", ""); %#ok<AGROW>
    end
end
adjusted = ypea.experiment.stats.holm([pairs.p]);
rows = cell(1, numel(pairs));
for k = 1:numel(pairs)
    pairs(k).holm = adjusted(k);
    if adjusted(k) < alpha
        if pairs(k).a12 > 0.5
            pairs(k).better = pairs(k).a;
        else
            pairs(k).better = pairs(k).b;
        end
    end
    better = pairs(k).better;
    if better == ""
        better = "no difference";
    end
    rows{k} = [cell_(pairs(k).a), cell_(pairs(k).b), cell_(sprintf("%.3g", pairs(k).p)), ...
        cell_(sprintf("%.3g", adjusted(k))), cell_(sprintf("%.2f", pairs(k).a12)), cell_(pairs(k).effect), ...
        cell_(better)];
end
prefix = "";
if strlength(string(title)) > 0
    prefix = string(title) + ": ";
end
notes = [prefix + sprintf("Kruskal-Wallis test over %d algorithms: H = %.4g, p = %.3g.", numel(labels), kw.h, kw.p), ...
    sprintf("Wilcoxon rank sum test of each pair, with Holm adjusted p values over the %d pairs. " + ...
    "Better: the algorithm that is significantly better at alpha = %g.", numel(pairs), alpha), ...
    "A12: the chance that a run of A beats a run of B (Vargha and Delaney 2000), 0.5 means no difference."];
data = struct("kruskal", kw, "pairs", pairs, "labels", labels);
t = ypea.experiment.Table(["A", "B", "p", "Holm p", "A12", "Effect", "Better"], rows, [], notes, data);
end

function c = cell_(text)
c = struct("text", string(text), "bold", false, "mark", "");
end
