classdef Table
    %TABLE A table of results, with exports to CSV, LaTeX, Markdown, HTML and a MATLAB table.
    %   header is a string row of column names. rows is a cell array of rows, each
    %   a struct array of cells with text, bold and mark. groups holds the row
    %   numbers where a new group starts (drawn as rules), notes the lines printed
    %   under the table, and data the numbers behind it.
    %
    %   Marks of the rank sum test: "+" (better than the control), "=" (no
    %   significant difference) and a minus sign (worse). The minus sign is U+2212
    %   in CSV, Markdown and HTML, and $-$ in LaTeX.

    properties
        header  % column names, a string row
        rows  % a cell array of rows, each a struct array of cells with text, bold and mark
        groups  % row numbers where a new group starts (drawn as rules)
        notes  % lines printed under the table
        data  % the numbers behind the table
    end

    methods
        function obj = Table(header, rows, groups, notes, data)
            if nargin < 3
                groups = [];
            end
            if nargin < 4
                notes = strings(1, 0);
            end
            if nargin < 5
                data = struct();
            end
            obj.header = string(header(:)');
            obj.rows = rows;
            obj.groups = groups;
            obj.notes = string(notes);
            obj.data = data;
        end

        function text = to_csv(obj, path)
            %TO_CSV The table as CSV text, also written to path when given.
            lines = csv_line(obj.header);
            cells = obj.cells("", plain_marks());
            for i = 1:numel(cells)
                lines(end + 1) = csv_line(cells{i}); %#ok<AGROW>
            end
            text = strjoin(lines, newline) + newline;
            if nargin >= 2
                save_text(text, path);
            end
        end

        function text = to_markdown(obj, path)
            %TO_MARKDOWN The table as Markdown text with its notes, also written to path when given.
            esc = @(s) replace(s, "|", "\|");
            align = [":---", ":---", repmat("---:", 1, numel(obj.header) - 2)];
            lines = ["| " + strjoin(esc(obj.header), " | ") + " |", "|" + strjoin(align, "|") + "|"];
            cells = obj.cells("**%s**", plain_marks(), esc);
            for i = 1:numel(cells)
                lines(end + 1) = "| " + strjoin(cells{i}, " | ") + " |"; %#ok<AGROW>
            end
            if ~isempty(obj.notes)
                lines = [lines, "", obj.notes];
            end
            text = strjoin(lines, newline) + newline;
            if nargin >= 2
                save_text(text, path);
            end
        end

        function text = to_latex(obj, path, varargin)
            %TO_LATEX A booktabs table (needs \usepackage{booktabs}).
            %   text = t.to_latex(path, caption="", label="")
            o = ypea.internal.parse_args(varargin, strings(1, 0), struct("caption", "", "label", ""), "to_latex");
            cols = "ll" + join(repmat("r", 1, numel(obj.header) - 2), "");
            lines = ["\begin{table}[htbp]", "\centering"];
            if strlength(string(o.caption)) > 0
                lines(end + 1) = "\caption{" + tex(string(o.caption)) + "}";
            end
            if strlength(string(o.label)) > 0
                lines(end + 1) = "\label{" + string(o.label) + "}";
            end
            heads = "\textbf{" + arrayfun(@tex, obj.header) + "}";
            lines = [lines, "\begin{tabular}{" + cols + "}", "\toprule", strjoin(heads, " & ") + " \\", "\midrule"];
            marks = struct("plus", "$+$", "equal", "$=$", "minus", "$-$");
            cells = obj.cells("\textbf{%s}", marks, @tex);
            for i = 1:numel(cells)
                if any(obj.groups == i) && i > 1
                    lines(end + 1) = "\midrule"; %#ok<AGROW>
                end
                lines(end + 1) = strjoin(cells{i}, " & ") + " \\"; %#ok<AGROW>
            end
            lines = [lines, "\bottomrule", "\end{tabular}"];
            for n = obj.notes
                lines(end + 1) = "\par\smallskip\footnotesize " + tex(n); %#ok<AGROW>
            end
            lines(end + 1) = "\end{table}";
            text = strjoin(lines, newline) + newline;
            if nargin >= 2 && ~isempty(path)
                save_text(text, path);
            end
        end

        function text = to_html(obj, path)
            %TO_HTML The table as an HTML fragment with its notes, also written to path when given.
            lines = ["<table>", "<thead><tr>" + join("<th>" + html_escape(obj.header) + "</th>", "") + ...
                "</tr></thead>", "<tbody>"];
            cells = obj.cells("<b>%s</b>", plain_marks(), @html_escape);
            for i = 1:numel(cells)
                cls = "";
                if any(obj.groups == i) && i > 1
                    cls = " class=""group""";
                end
                lines(end + 1) = "<tr" + cls + ">" + join("<td>" + cells{i} + "</td>", "") + "</tr>"; %#ok<AGROW>
            end
            lines(end + 1) = "</tbody></table>";
            for n = obj.notes
                lines(end + 1) = "<p class=""note"">" + html_escape(n) + "</p>"; %#ok<AGROW>
            end
            text = strjoin(lines, newline) + newline;
            if nargin >= 2
                save_text(text, path);
            end
        end

        function t = to_table(obj)
            %TO_TABLE A MATLAB table of the cell texts (Python's to_dataframe).
            cells = obj.cells("", plain_marks());
            t = cell2table(cellstr(vertcat(cells{:})), "VariableNames", cellstr(obj.header));
        end

        function disp(obj)
            fprintf("%s", obj.to_markdown());
        end
    end

    methods (Access = private)
        function out = cells(obj, bold, marks, esc)
            % the cell texts of each row, with bold and marks in the given format
            if nargin < 4
                esc = @(s) s;
            end
            out = cell(1, numel(obj.rows));
            for i = 1:numel(obj.rows)
                row = obj.rows{i};
                line = strings(1, numel(row));
                for j = 1:numel(row)
                    c = row(j);
                    t = esc(c.text);
                    if c.bold && strlength(bold) > 0
                        t = replace(bold, "%s", t);
                    end
                    if c.mark ~= ""
                        t = t + " " + mark_text(marks, c.mark);
                    end
                    line(j) = t;
                end
                out{i} = line;
            end
        end
    end
end

function m = plain_marks()
m = struct("plus", "+", "equal", "=", "minus", string(char(8722)));
end

function t = mark_text(marks, mark)
switch mark
    case "+"
        t = marks.plus;
    case "="
        t = marks.equal;
    otherwise
        t = marks.minus;
end
end

function line = csv_line(fields)
% one CSV line, with quotes around fields that need them (as Python's csv module)
fields = string(fields);
for k = 1:numel(fields)
    f = fields(k);
    if contains(f, [",", """", newline, char(13)])
        fields(k) = """" + replace(f, """", """""") + """";
    end
end
line = strjoin(fields, ",");
end

function s = tex(s)
s = string(s);
pairs = ["\", "\textbackslash{}"; "&", "\&"; "%", "\%"; "$", "\$"; "#", "\#"; "_", "\_"; "{", "\{"; ...
    "}", "\}"; "~", "\textasciitilde{}"; "^", "\^{}"; string(char(8722)), "$-$"];
for k = 1:size(pairs, 1)  % in this order, as Python's tables._tex
    s = replace(s, pairs(k, 1), pairs(k, 2));
end
end

function s = html_escape(s)
s = string(s);
s = replace(s, "&", "&amp;");
s = replace(s, "<", "&lt;");
s = replace(s, ">", "&gt;");
s = replace(s, """", "&quot;");
s = replace(s, "'", "&#x27;");
end

function save_text(text, path)
path = string(path);
folder = fileparts(path);
if strlength(folder) > 0 && ~isfolder(folder)
    mkdir(folder);
end
fid = fopen(path, "w", "n", "UTF-8");
fwrite(fid, unicode2native(char(text), "UTF-8"));
fclose(fid);
end
