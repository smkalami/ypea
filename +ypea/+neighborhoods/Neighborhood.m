classdef (Abstract) Neighborhood < handle
    %NEIGHBORHOOD Moves of one variable, for the local search methods.
    %   A neighborhood lists the moves of one solution (moves), draws random
    %   ones (sample), builds the neighbors (codes) and gives each move its
    %   tabu attributes (attributes). Each variable type has one subclass:
    %
    %   Type             Kinds (the first is the basic move)
    %   Permutation      swap, insertion, inversion
    %   Integer          step (plus or minus 1), reset (another value)
    %   Binary           flip
    %   Real             coordinate (one component plus or minus step), gaussian
    %   Selection        replace (an item with an unused one), swap (two positions)
    %   BinarySelection  swap (a one and a zero)
    %   Partition, BinaryPartition  move (an item to another group), swap
    %   FixedSum         transfer (part of one element to another with the same sum)
    %
    %   ypea.neighborhoods.for_variable(var, kinds) makes the neighborhood of
    %   a variable. A solution's value is split into rows (one per row of a
    %   variable with count, otherwise one). A move is a row of a matrix: the
    %   row number, then the move's own columns, with 1-based positions and
    %   items. Attribute keys are 0-based numbers as in Python, -1 for none.

    properties (SetAccess = protected)
        var             % the variable
        kinds           % the move kinds in use, a string row
    end

    properties (SetAccess = protected, Hidden)
        row_size = 0             % elements of one row (positions, components or items)
        row_attributes_size = 0  % size of one row's attribute space
        rows = 1                 % rows of the variable
    end

    properties (Abstract, Constant)
        all_kinds  % every kind of this type, a string row
    end

    methods (Abstract)
        n = row_count(obj, row, kind)
        M = row_moves(obj, row, kind)
        M = row_sample(obj, row, kind, size_, rng)
        Y = row_apply(obj, row, kind, M)          % new row values: a matrix (one per row) or a cell
        [made, checked] = row_attributes(obj, row, kind, M)
        t = row_touched(obj, row, kind, M)        % touched elements (0-based), or [] for all
    end

    methods
        function obj = Neighborhood(var, kinds)
            obj.var = var;
            if nargin < 2 || isempty(kinds)
                kinds = obj.all_kinds;
            end
            kinds = string(kinds);
            bad = setdiff(kinds, obj.all_kinds);
            if ~isempty(bad) || isempty(kinds)
                error("ypea:moves", "%s: unknown move kinds [%s], choose from %s.", var.name, ...
                    strjoin(bad, ", "), strjoin(obj.all_kinds, ", "));
            end
            obj.kinds = reshape(kinds, 1, []);
            if isa(var, "ypea.RowVariable")
                obj.rows = var.rows;
            end
        end

        function rows_of = split(obj, block)
            % the row values of a variable's code block (1 x code_size), as a cell
            value = obj.var.value_at(obj.var.decode(block), 1);
            if isa(obj.var, "ypea.RowVariable")
                rows_of = obj.var.value_rows(value);
            else
                rows_of = {reshape(value, 1, [])};
            end
        end

        function R = row_codes(obj, Y)
            % code blocks of new row values (one per row of R)
            R = obj.var.encode_row_block(Y);
        end

        function n = count(obj, rows_of, kind)
            n = 0;
            for r = 1:numel(rows_of)
                n = n + obj.row_count(rows_of{r}, kind);
            end
        end

        function n = sample_count(obj, rows_of, kind)
            %SAMPLE_COUNT How many random moves a pass draws when the neighborhood is unlimited.
            n = obj.count(rows_of, kind);
        end

        function M = moves(obj, rows_of, kind)
            parts = {};
            for r = 1:numel(rows_of)
                m = obj.row_moves(rows_of{r}, kind);
                if ~isempty(m)
                    parts{end + 1} = [repmat(r, size(m, 1), 1), m]; %#ok<AGROW>
                end
            end
            if isempty(parts)
                M = zeros(0, 2);
            else
                M = vertcat(parts{:});
            end
        end

        function M = sample(obj, rows_of, kind, size_, rng)
            ok = [];
            for r = 1:numel(rows_of)
                if obj.row_count(rows_of{r}, kind) > 0
                    ok(end + 1) = r; %#ok<AGROW>
                end
            end
            M = zeros(0, 2);
            if isempty(ok) || size_ == 0
                return
            end
            if isscalar(ok)
                which = repmat(ok, size_, 1);
            else
                which = reshape(ok(rng.index(numel(ok), size_, 1)), [], 1);
            end
            parts = {};
            for r = ok
                n = sum(which == r);
                if n > 0
                    m = obj.row_sample(rows_of{r}, kind, n, rng);
                    parts{end + 1} = [repmat(r, n, 1), m]; %#ok<AGROW>
                end
            end
            M = vertcat(parts{:});
        end

        function C = codes(obj, block, rows_of, kind, M)
            %CODES Code blocks of the neighbors (one per move), from the variable's block.
            C = repmat(block, size(M, 1), 1);
            if isa(obj.var, "ypea.RowVariable")
                width = obj.var.row_code_size;
            else
                width = numel(block);
            end
            for r = reshape(unique(M(:, 1)), 1, [])
                idx = find(M(:, 1) == r);
                Y = obj.row_apply(rows_of{r}, kind, M(idx, 2:end));
                C(idx, (r - 1) * width + (1:width)) = obj.row_codes(Y);
            end
        end

        function [made, checked] = attributes(obj, rows_of, kind, M)
            n = size(M, 1);
            made = -ones(n, 2);
            checked = -ones(n, 2);
            for r = reshape(unique(M(:, 1)), 1, [])
                idx = M(:, 1) == r;
                [m, c] = obj.row_attributes(rows_of{r}, kind, M(idx, 2:end));
                offset = (r - 1) * obj.row_attributes_size;
                made(idx, :) = ypea.neighborhoods.Neighborhood.shift(m, offset);
                checked(idx, :) = ypea.neighborhoods.Neighborhood.shift(c, offset);
            end
        end

        function t = touched(obj, rows_of, kind, M)
            %TOUCHED Elements a move changes, as 0-based keys (n x 2, -1 for none), or [] for all.
            t = -ones(size(M, 1), 2);
            for r = reshape(unique(M(:, 1)), 1, [])
                idx = M(:, 1) == r;
                e = obj.row_touched(rows_of{r}, kind, M(idx, 2:end));
                if isempty(e)
                    t = [];
                    return
                end
                t(idx, :) = ypea.neighborhoods.Neighborhood.shift(e, (r - 1) * obj.row_size);
            end
        end
    end

    methods (Static, Hidden)
        function k = shift(a, offset)
            % pad to 2 columns with -1, and add offset to the keys that are not -1
            k = -ones(size(a, 1), 2);
            k(:, 1:size(a, 2)) = a;
            k(k >= 0) = k(k >= 0) + offset;
        end

        function P = pairs(n)
            % all pairs i < j of 1..n, in the order (1,2), (1,3), ..., (2,3), ...
            [j, i] = find(tril(true(n), -1));
            P = [i, j];
        end

        function P = two(rng, n, size_)
            % size_ random pairs of distinct positions in 1..n, as (i, j) with i < j
            i = rng.integers(0, n, size_, 1);
            j = mod(i + 1 + rng.integers(0, n - 1, size_, 1), n);
            P = [min(i, j), max(i, j)] + 1;
        end
    end
end
