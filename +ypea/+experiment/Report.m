classdef Report < handle
    %REPORT Results of an experiment, built from its run records: tables, figures and an HTML page.
    %   Make one with exp.report(), or later from the output folder alone with
    %   ypea.experiment.Report.load(path).
    %
    %   metric="error" uses |f - optimum| (smaller is better). On problems without
    %   a known optimum it falls back to the objective value, compared by the
    %   problem sense.
    %
    %   With several objectives the metrics are "igd" (smaller is better) and
    %   "hypervolume" (larger is better), as stored by the runner. There,
    %   metric="error" means IGD, or the hypervolume on problems without a true front.
    %
    %   zero_below: errors below this value count as 0 (default [], the raw values).

    properties
        zero_below = []  % errors below this value count as 0, or [] for the raw values
    end

    properties (SetAccess = private)
        metadata  % the experiment's metadata (metadata.json), a struct
        output  % the experiment's output folder, or [] for an experiment in memory
        labels    % string row
        problems  % string row of problem names
    end

    properties (Access = private)
        problem_meta  % containers.Map: problem name to its metadata
        runs          % containers.Map: label and problem to a cell array of records
        algorithm_meta  % containers.Map: label to class and params
    end

    methods
        function obj = Report(metadata, records, output)
            if nargin < 3
                output = [];
            end
            obj.metadata = metadata;
            obj.output = output;
            obj.labels = string(metadata.labels(:)');
            items = as_cell(metadata.problems);
            obj.problems = strings(1, numel(items));
            obj.problem_meta = containers.Map();
            for q = 1:numel(items)
                obj.problems(q) = string(items{q}.name);
                obj.problem_meta(char(obj.problems(q))) = items{q};
            end
            % JSON objects keyed by label come back with field names made valid, in the
            % sorted order of the keys
            obj.algorithm_meta = containers.Map();
            sorted = sort(cellstr(obj.labels));
            fields = fieldnames(metadata.algorithms);
            for a = 1:numel(sorted)
                obj.algorithm_meta(sorted{a}) = metadata.algorithms.(fields{a});
            end
            obj.runs = containers.Map();
            records = as_cell(records);
            order = zeros(1, numel(records));
            for k = 1:numel(records)
                order(k) = records{k}.run;
            end
            [~, idx] = sort(order);
            for k = idx
                r = records{k};
                id = run_id(r.label, r.problem);
                if isKey(obj.runs, id)
                    obj.runs(id) = [obj.runs(id), {r}];
                else
                    obj.runs(id) = {r};
                end
            end
        end

        function recs = records(obj, label, problem)
            %RECORDS The run records of one algorithm on one problem, in run order (a cell array).
            id = run_id(label, problem);
            recs = {};
            if isKey(obj.runs, id)
                recs = obj.runs(id);
            end
        end

        function tf = smaller_is_better(obj, problem, metric)
            %SMALLER_IS_BETTER True when smaller values of metric are better on problem.
            if nargin < 3
                metric = "error";
            end
            key = obj.key(problem, metric);
            p = obj.problem_meta(char(problem));
            tf = any(key == ["error", "igd"]) || (key == "obj_value" && string(p.sense) == "min");
        end

        function v = values(obj, label, problem, metric)
            %VALUES Final values of the runs of one algorithm on one problem, a column.
            %   The value of a single-objective run is that of its best feasible
            %   solution. A run that found no feasible solution gets the worst value
            %   (infinite), so it loses every comparison, and tables count it in a
            %   "Feasible" row.
            if nargin < 4
                metric = "error";
            end
            key = obj.key(problem, metric);
            recs = obj.records(label, problem);
            v = zeros(numel(recs), 1);
            worst = Inf;
            if ~obj.smaller_is_better(problem, metric)
                worst = -Inf;
            end
            opt = [];
            if key == "error"
                opt = num(obj.problem_meta(char(problem)).optimum);
            end
            for k = 1:numel(recs)
                r = recs{k};
                if any(key == ["igd", "hypervolume"])
                    v(k) = num(r.indicators.(key));
                    continue
                end
                best = r.result.best;
                if num(best.violation) > 0  % under the penalty rule a feasible solution may still exist
                    best = [];
                    if isfield(r.result, "best_feasible")
                        best = r.result.best_feasible;
                    end
                end
                if isempty(best)
                    v(k) = worst;
                elseif key == "error"
                    v(k) = abs(num(best.obj_value) - opt);
                else
                    v(k) = num(best.obj_value);
                end
            end
            if key == "error"
                v = obj.floor_(v);
            end
        end

        function [grid, Y] = curves(obj, label, problem, metric, grid)
            %CURVES Best value so far of each run at the evaluations in grid.
            %   [grid, Y] = report.curves(label, problem, metric="error", grid=[]) with
            %   one row of Y per run. The default grid has 200 points up to the largest
            %   NFE. With several objectives the values are IGD or hypervolume at the
            %   checkpoints (the default grid), and each grid point takes the last
            %   checkpoint at or before it.
            if nargin < 4
                metric = "error";
            end
            if nargin < 5 || isempty(grid)
                grid = obj.grid_of(problem);
            end
            grid = reshape(double(grid), 1, []);
            key = obj.key(problem, metric);
            opt = [];
            if key == "error"
                opt = num(obj.problem_meta(char(problem)).optimum);
            end
            recs = obj.records(label, problem);
            Y = zeros(numel(recs), numel(grid));
            for k = 1:numel(recs)
                r = recs{k};
                if any(key == ["igd", "hypervolume"])
                    cp = r.checkpoints;
                    if isempty(cp)
                        error("ypea:settings", "the runs on %s have no checkpoints (they need max_nfe)", problem);
                    end
                    t_nfe = nums(cp.nfe);
                    t_f = nums(cp.(key));
                else
                    t_nfe = nums(r.result.trace.nfe);
                    t_f = nums(r.result.trace.obj_value);
                end
                y = nan(1, numel(grid));
                for g = 1:numel(grid)
                    idx = sum(t_nfe <= grid(g));
                    if idx > 0
                        y(g) = t_f(idx);
                    end
                end
                if ~isempty(opt)
                    y = obj.floor_(abs(y - opt));
                end
                Y(k, :) = y;
            end
        end

        function t = table(obj, varargin)
            %TABLE Comparison table, a ypea.experiment.Table.
            %   t = report.table(stat="mean", metric="error", test="wilcoxon", baseline="", ...
            %       alpha=0.05, fmt="%.3e", stats=["mean" "std" "best" "worst" "median"])
            %   Statistics per algorithm and problem with the best in bold, Wilcoxon rank
            %   sum marks and a win/tie/loss row against the control (baseline, or the
            %   best ranked algorithm), and Friedman average ranks of stat with Holm
            %   adjusted post hoc p values (Derrac et al. 2011). test="" skips the rank
            %   sum test. Export with to_csv, to_latex, to_markdown, to_html or to_table.
            o = ypea.internal.parse_args(varargin, strings(1, 0), struct("stat", "mean", "metric", "error", ...
                "test", "wilcoxon", "baseline", "", "alpha", 0.05, "fmt", "%.3e", ...
                "stats", ["mean", "std", "best", "worst", "median"]), "Report.table");
            np = numel(obj.problems);
            na = numel(obj.labels);
            samples = cell(np, na);
            smaller = false(1, np);
            for i = 1:np
                for j = 1:na
                    samples{i, j} = obj.values(obj.labels(j), obj.problems(i), o.metric);
                end
                smaller(i) = obj.smaller_is_better(obj.problems(i), o.metric);
            end
            t = ypea.experiment.tables.comparison_table(samples, obj.labels, obj.problems, smaller, ...
                "stat", o.stat, "stats", o.stats, "test", o.test, "baseline", o.baseline, "alpha", o.alpha, ...
                "fmt", o.fmt, "metric", obj.shown(o.metric));
        end

        function t = pairwise(obj, problem, varargin)
            %PAIRWISE All pairs of algorithms on one problem, a ypea.experiment.Table.
            %   t = report.pairwise(problem, metric="error", alpha=0.05)
            %   The Wilcoxon rank sum p value of each pair, its Holm adjusted p value
            %   over all pairs, and the A12 effect size with its label (Vargha and
            %   Delaney 2000). A note gives the Kruskal-Wallis test over all
            %   algorithms. Use it when no single algorithm is the control.
            o = ypea.internal.parse_args(varargin, strings(1, 0), struct("metric", "error", "alpha", 0.05), ...
                "Report.pairwise");
            samples = cell(1, numel(obj.labels));
            for j = 1:numel(obj.labels)
                samples{j} = obj.values(obj.labels(j), problem, o.metric);
            end
            t = ypea.experiment.tables.pairwise_table(samples, obj.labels, obj.smaller_is_better(problem, o.metric), ...
                o.alpha, problem);
        end

        function e = evals_to_target(obj, label, problem, target, varargin)
            %EVALS_TO_TARGET Evaluations each run needed to reach a target, a column (Inf when never).
            %   e = report.evals_to_target(label, problem, target, metric="error")
            %   A run reaches the target when its value of metric is at least as good:
            %   an error or IGD at or below it, a hypervolume at or above it, an
            %   objective value at or beyond it in the problem's sense. With one
            %   objective only feasible solutions count, and the evaluation is exact.
            %   With several objectives it is the first checkpoint at which the target
            %   was met, so it is as fine as the checkpoints.
            o = ypea.internal.parse_args(varargin, strings(1, 0), struct("metric", "error"), "Report.evals_to_target");
            key = obj.key(problem, o.metric);
            smaller = obj.smaller_is_better(problem, o.metric);
            recs = obj.records(label, problem);
            e = inf(numel(recs), 1);
            for k = 1:numel(recs)
                r = recs{k};
                if any(key == ["igd", "hypervolume"])
                    cp = r.checkpoints;
                    if isempty(cp)
                        error("ypea:settings", "the runs on %s have no checkpoints (they need max_nfe)", problem);
                    end
                    nfe = nums(cp.nfe);
                    f = nums(cp.(key));
                elseif isfield(r.result, "feasible_trace") && ~isempty(r.result.feasible_trace)
                    nfe = nums(r.result.feasible_trace.nfe);
                    f = nums(r.result.feasible_trace.obj_value);
                else  % a run stored without it
                    ok = nums(r.result.trace.violation) <= 0;
                    nfe = nums(r.result.trace.nfe);
                    f = nums(r.result.trace.obj_value);
                    nfe = nfe(ok);
                    f = f(ok);
                end
                if key == "error"
                    f = obj.floor_(abs(f - num(obj.problem_meta(char(problem)).optimum)));
                end
                if smaller
                    first = find(f <= target, 1);
                else
                    first = find(f >= target, 1);
                end
                if ~isempty(first)
                    e(k) = nfe(first);
                end
            end
        end

        function t = fixed_target(obj, target, varargin)
            %FIXED_TARGET Fixed-target table, a ypea.experiment.Table.
            %   t = report.fixed_target(target, metric="error", fmt="%.4g")
            %   For each algorithm and problem, how many runs reached target and the
            %   expected running time (ERT): the evaluations spent by all runs divided
            %   by the number of runs that reached the target (Auger and Hansen 2005).
            %   The lowest ERT is in bold. target is one number for all problems, or a
            %   containers.Map or struct from problem name to number. See
            %   evals_to_target for when a run reaches the target.
            %
            %   Auger, A. and Hansen, N. (2005). Performance evaluation of an advanced
            %   local search evolutionary algorithm. IEEE Congress on Evolutionary
            %   Computation, 1777 to 1784.
            o = ypea.internal.parse_args(varargin, strings(1, 0), struct("metric", "error", "fmt", "%.4g"), ...
                "Report.fixed_target");
            np = numel(obj.problems);
            na = numel(obj.labels);
            targets = zeros(1, np);
            missing = strings(1, 0);
            for i = 1:np
                p = obj.problems(i);
                if isnumeric(target)
                    targets(i) = target;
                elseif isa(target, "containers.Map") && isKey(target, char(p))
                    targets(i) = target(char(p));
                elseif isstruct(target) && isfield(target, char(p))
                    targets(i) = target.(char(p));
                else
                    missing(end + 1) = p; %#ok<AGROW>
                end
            end
            if ~isempty(missing)
                error("ypea:settings", "target has no value for %s", strjoin(missing, ", "));
            end
            hits = cell(np, na);
            spent = cell(np, na);
            for i = 1:np
                for j = 1:na
                    hits{i, j} = obj.evals_to_target(obj.labels(j), obj.problems(i), targets(i), "metric", o.metric);
                    recs = obj.records(obj.labels(j), obj.problems(i));
                    spent{i, j} = cellfun(@(r) num(r.result.nfe), recs(:));
                end
            end
            t = ypea.experiment.tables.fixed_target_table(hits, spent, obj.labels, obj.problems, targets, ...
                obj.shown(o.metric), o.fmt);
        end

        function ax = plot_ecdf(obj, problem, target, varargin)
            %PLOT_ECDF The share of runs of each algorithm that reached a target, against the evaluations.
            %   ax = report.plot_ecdf(problem, target, metric="error", ax=[])
            %   The empirical cumulative distribution of evals_to_target. A curve that
            %   rises earlier and higher is better.
            o = ypea.internal.parse_args(varargin, strings(1, 0), struct("metric", "error", "ax", []), ...
                "Report.plot_ecdf");
            hits = {};
            top = 1;
            for a = obj.labels
                recs = obj.records(a, problem);
                if ~isempty(recs)
                    hits = [hits, {char(a), obj.evals_to_target(a, problem, target, "metric", o.metric)}]; %#ok<AGROW>
                    top = max([top, cellfun(@(r) num(r.result.nfe), recs)]);
                end
            end
            ax = ypea.plot.ecdf(hits, top, "ax", o.ax, "title", sprintf("%s, target %g", problem, target));
        end

        function ax = plot_convergence(obj, problem, varargin)
            %PLOT_CONVERGENCE Median (or mean) best value against evaluations, with a 25 to 75 percent band.
            %   ax = report.plot_convergence(problem, metric="error", center="median", log=[], ax=[])
            o = ypea.internal.parse_args(varargin, strings(1, 0), struct("metric", "error", "center", "median", ...
                "log", [], "ax", []), "Report.plot_convergence");
            grid = obj.grid_of(problem);
            curves = {};
            for a = obj.labels
                if ~isempty(obj.records(a, problem))
                    [~, Y] = obj.curves(a, problem, o.metric, grid);
                    curves = [curves, {char(a), Y}]; %#ok<AGROW>
                end
            end
            ax = ypea.plot.band(grid, curves, "center", o.center, "log", o.log, "ax", o.ax, ...
                "ylabel", obj.ylabel_of(problem, o.metric, false), "title", problem);
        end

        function ax = plot_box(obj, problem, varargin)
            %PLOT_BOX Box plots of the final values of each algorithm on one problem.
            %   ax = report.plot_box(problem, metric="error", log=[], ax=[])
            o = ypea.internal.parse_args(varargin, strings(1, 0), struct("metric", "error", "log", [], "ax", []), ...
                "Report.plot_box");
            samples = {};
            for a = obj.labels
                if ~isempty(obj.records(a, problem))
                    samples = [samples, {char(a), obj.values(a, problem, o.metric)}]; %#ok<AGROW>
                end
            end
            ax = ypea.plot.boxes(samples, "log", o.log, "ax", o.ax, "ylabel", ...
                obj.ylabel_of(problem, o.metric, true), "title", problem);
        end

        function ax = plot_ranks(obj, varargin)
            %PLOT_RANKS Bar chart of the Friedman average ranks.
            %   ax = report.plot_ranks(stat="mean", metric="error", ax=[])
            o = ypea.internal.parse_args(varargin, strings(1, 0), struct("stat", "mean", "metric", "error", "ax", []), ...
                "Report.plot_ranks");
            t = obj.table("stat", o.stat, "metric", o.metric, "test", "");
            ranks = t.data.friedman.ranks;
            pairs = cell(1, 2 * numel(obj.labels));
            for a = 1:numel(obj.labels)
                pairs{2 * a - 1} = char(obj.labels(a));
                pairs{2 * a} = ranks(a);
            end
            ax = ypea.plot.rank_bars(pairs, "ax", o.ax);
        end

        function path = save_html(obj, varargin)
            %SAVE_HTML One self-contained HTML page with the settings, the table and the figures.
            %   path = report.save_html(path=[], stat="mean", metric="error", baseline="", figures=true)
            %   Figures are PNG images embedded in the page. path defaults to
            %   report.html in the output folder.
            if mod(numel(varargin), 2) == 1  % report.save_html(path, ...)
                varargin = [{"path"}, varargin];
            end
            o = ypea.internal.parse_args(varargin, strings(1, 0), struct("path", [], "stat", "mean", "metric", "error", ...
                "baseline", "", "figures", true), "Report.save_html");
            path = o.path;
            if isempty(path)
                if isempty(obj.output)
                    error("ypea:settings", "give a path (this report has no output folder)");
                end
                path = fullfile(string(obj.output), "report.html");
            end
            m = obj.metadata;
            parts = ["<h1>Experiment report</h1>", "<h2>Settings</h2>", "<table>"];
            for k = ["runs", "max_nfe", "max_iter", "seed", "started", "platform"]
                v = [];
                if isfield(m, k)
                    v = m.(k);
                end
                parts(end + 1) = "<tr><th>" + esc(k) + "</th><td>" + esc(text_of(v)) + "</td></tr>"; %#ok<AGROW>
            end
            versions = strings(1, 0);
            for f = string(fieldnames(m.versions))'
                versions(end + 1) = f + " " + string(m.versions.(f)); %#ok<AGROW>
            end
            parts(end + 1) = "<tr><th>versions</th><td>" + esc(strjoin(versions, ", ")) + "</td></tr>";
            parts(end + 1) = "</table><h2>Algorithms</h2><table>";
            for a = obj.labels
                info = obj.algorithm_meta(char(a));
                params = jsonencode(info.params);
                parts(end + 1) = "<tr><th>" + esc(a) + "</th><td><code>" + esc(info.class) + "(" + ...
                    esc(params(2:end - 1)) + ")</code></td></tr>"; %#ok<AGROW>
            end
            parts(end + 1) = "</table>";
            parts(end + 1) = "<h2>Results (" + esc(o.stat) + " " + esc(obj.shown(o.metric)) + ")</h2>";
            parts(end + 1) = obj.table("stat", o.stat, "metric", o.metric, "baseline", o.baseline).to_html();
            if o.figures && ~isempty(which("ypea.plot.band"))
                makes = {@(ax) obj.plot_ranks("stat", o.stat, "metric", o.metric, "ax", ax)};
                for p = obj.problems
                    makes{end + 1} = @(ax) obj.plot_convergence(p, "metric", o.metric, "ax", ax); %#ok<AGROW>
                    makes{end + 1} = @(ax) obj.plot_box(p, "metric", o.metric, "ax", ax); %#ok<AGROW>
                end
                parts(end + 1) = "<h2>Figures</h2><div class=""figs"">";
                for k = 1:numel(makes)  % draw, encode and close one figure at a time
                    parts(end + 1) = "<img alt=""figure"" src=""data:image/png;base64," + png_of(makes{k}) + """>"; %#ok<AGROW>
                end
                parts(end + 1) = "</div>";
            end
            page = "<!doctype html><html lang=""en""><head><meta charset=""utf-8""><title>Experiment report" + ...
                "</title><style>" + css() + "</style></head><body>" + join(parts, "") + "</body></html>" + newline;
            path = string(path);
            folder = fileparts(path);
            if strlength(folder) > 0 && ~isfolder(folder)
                mkdir(folder);
            end
            fid = fopen(path, "w", "n", "UTF-8");
            fwrite(fid, unicode2native(char(page), "UTF-8"));
            fclose(fid);
        end
    end

    methods (Static)
        function obj = load(path)
            %LOAD The report of an experiment's output folder.
            [meta, records] = ypea.experiment.store.load(path);
            obj = ypea.experiment.Report(meta, records, string(path));
        end
    end

    methods (Access = private)
        function k = key(obj, problem, metric)
            % the stored value behind metric on problem: "error", "obj_value", "igd" or "hypervolume"
            metric = string(metric);
            if ~any(metric == ["error", "obj_value", "igd", "hypervolume"])
                error("ypea:settings", "metric must be one of error, obj_value, igd, hypervolume");
            end
            p = obj.problem_meta(char(problem));
            if ischar(p.sense) || (isstring(p.sense) && isscalar(p.sense))
                if any(metric == ["igd", "hypervolume"])
                    error("ypea:settings", "%s has one objective: use metric ""error"" or ""obj_value""", problem);
                end
                if metric == "error" && ~isempty(num_or_empty(p.optimum))
                    k = "error";
                else
                    k = "obj_value";
                end
                return
            end
            has_front = isfield(p, "indicators") && ~isempty(p.indicators.front_points);
            if metric == "obj_value" || (metric == "igd" && ~has_front)
                if has_front
                    error("ypea:settings", "%s has several objectives and no single-objective value: use " + ...
                        "metric ""igd"" or ""hypervolume""", problem);
                end
                error("ypea:settings", "%s has several objectives and no true front: use metric ""hypervolume""", ...
                    problem);
            end
            if metric ~= "error"
                k = metric;
            elseif has_front
                k = "igd";
            else
                k = "hypervolume";
            end
        end

        function v = floor_(obj, v)
            if ~isempty(obj.zero_below)
                v(v < obj.zero_below) = 0;
            end
        end

        function g = grid_of(obj, problem)
            p = obj.problem_meta(char(problem));
            if ~(ischar(p.sense) || (isstring(p.sense) && isscalar(p.sense)))
                % several objectives: the checkpoints of the longest run
                g = 1;
                top = -Inf;
                for a = obj.labels
                    recs = obj.records(a, problem);
                    for k = 1:numel(recs)
                        cp = recs{k}.checkpoints;
                        if ~isempty(cp) && max(nums(cp.nfe)) > top
                            top = max(nums(cp.nfe));
                            g = nums(cp.nfe)';
                        end
                    end
                end
                return
            end
            top = 1;
            for a = obj.labels
                recs = obj.records(a, problem);
                for k = 1:numel(recs)
                    top = max(top, recs{k}.result.nfe);
                end
            end
            g = unique(ypea.internal.round_even(linspace(1, top, 200)));
        end

        function name = shown(obj, metric)
            % the metric's name in notes and titles: IGD or hypervolume when every problem has
            % several objectives and metric="error" resolves to the same one
            metric = string(metric);
            keys = strings(1, numel(obj.problems));
            for q = 1:numel(obj.problems)
                keys(q) = obj.key(obj.problems(q), metric);
            end
            keys = unique(keys);
            if metric == "error" && numel(keys) == 1 && any(keys == ["igd", "hypervolume"])
                metric = keys;
            end
            if metric == "igd"
                name = "IGD";
            else
                name = metric;
            end
        end

        function label = ylabel_of(obj, problem, metric, final)
            key = obj.key(problem, metric);
            if final
                names = struct("error", "error", "obj_value", "objective value", "igd", "IGD", ...
                    "hypervolume", "hypervolume");
                label = "Final " + names.(key);
                return
            end
            names = struct("error", "Error", "obj_value", "Best objective value", "igd", "IGD", ...
                "hypervolume", "Hypervolume");
            label = names.(key);
        end
    end
end

function id = run_id(label, problem)
id = sprintf("%s\n%s", label, problem);
end

function c = as_cell(x)
% a JSON list as a cell array (jsondecode gives a struct array when the items share fields)
if isstruct(x)
    c = num2cell(x(:)');
elseif iscell(x)
    c = x(:)';
else
    c = {x};
end
end

function x = num(v)
% a number from JSON: "inf", "-inf" and "nan" are text, null is empty (NaN here)
if isempty(v)
    x = NaN;
elseif ischar(v) || isstring(v)
    x = str2double(v);
    if isnan(x)
        switch lower(string(v))
            case "inf"
                x = Inf;
            case "-inf"
                x = -Inf;
        end
    end
elseif iscell(v)
    x = num(v{1});
else
    x = double(v);
end
end

function x = num_or_empty(v)
x = [];
if ~isempty(v)
    x = num(v);
end
end

function x = nums(v)
% a column of numbers from a JSON list
if iscell(v)
    x = cellfun(@num, v(:));
else
    x = double(v(:));
end
end

function t = text_of(v)
if isempty(v)
    t = "None";
elseif isnumeric(v) || islogical(v)
    t = strjoin(string(v(:)'), ", ");
else
    t = string(v);
end
end

function s = esc(s)
s = string(s);
s = replace(s, "&", "&amp;");
s = replace(s, "<", "&lt;");
s = replace(s, ">", "&gt;");
s = replace(s, """", "&quot;");
s = replace(s, "'", "&#x27;");
end

function b64 = png_of(make)
% draw one figure in an invisible window, and return its PNG as base64 text
fig = figure("Visible", "off");
cleanup = onCleanup(@() close(fig));
ax = axes(fig);
make(ax);
file = [tempname, '.png'];
exportgraphics(ax, file, "Resolution", 150);
fid = fopen(file, "r");
bytes = fread(fid, Inf, "*uint8")';
fclose(fid);
delete(file);
b64 = string(matlab.net.base64encode(bytes));
end

function c = css()
c = "body{font-family:system-ui,sans-serif;margin:2em auto;max-width:72em;padding:0 1em;color:#222;" + newline + ...
    "background:#fff}table{border-collapse:collapse;margin:1em 0;font-size:.9em}th,td{padding:.25em .6em;" + newline + ...
    "text-align:right;border-bottom:1px solid #ddd}th:first-child,td:first-child,td:nth-child(2){text-align:left}" + ...
    newline + "tr.group td{border-top:2px solid #888}.note{font-size:.85em;color:#555}.figs img{width:32em;max-width:100%}";
end
