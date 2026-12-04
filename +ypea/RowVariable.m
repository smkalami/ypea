classdef (Abstract) RowVariable < ypea.Variable
    %ROWVARIABLE A variable made of count independent rows (for example several permutations).
    %   The codes are count blocks of row_code_size codes, one after
    %   another. Row i of a value comes from block i. Subclasses implement
    %   decode_rows and encode_rows on matrices with one block per row.

    properties (SetAccess = protected)
        count          % number of rows, or [] for a single row
    end

    properties (SetAccess = protected, Hidden)
        rows           % number of blocks (1 when count is empty)
        row_code_size  % codes per block
        row_shape      % size of the value of one block
    end

    methods (Abstract, Access = protected)
        out = decode_rows(obj, R)   % R: m x row_code_size. Numeric m x numel(row value), or an m x 1 cell
        R = encode_rows(obj, values) % values: a cell of row values. R: m x row_code_size
    end

    methods
        function values = decode(obj, codes)
            n = size(codes, 1);
            R = reshape(codes', obj.row_code_size, obj.rows * n)';
            out = obj.decode_rows(R);
            if ~obj.array_valued
                if isempty(obj.count)
                    values = out;
                else
                    values = cell(n, 1);
                    for i = 1:n
                        values{i} = vertcat(out{(i - 1) * obj.rows + (1:obj.rows)});
                    end
                end
                return
            end
            m = size(out, 2);
            if isempty(obj.count)
                flat = out;
            elseif obj.row_shape(1) == 1
                % value is count x k: flatten each solution's block of rows in column order
                flat = reshape(permute(reshape(out', m, obj.rows, n), [2 1 3]), obj.rows * m, n)';
            else
                % value is r x c x count: pages one after another
                flat = reshape(out', m * obj.rows, n)';
            end
            values = obj.to_batch(flat);
        end

        function codes = encode(obj, value)
            rows_of = obj.split_rows(value);
            R = obj.encode_rows(rows_of);
            codes = reshape(R', 1, []);
        end
    end

    methods (Hidden)
        function rows_of = value_rows(obj, value)
            % the row values of one value, as a cell (for the neighborhoods)
            rows_of = obj.split_rows(value);
        end

        function R = encode_row_block(obj, Y)
            % codes of row values (one per row of R): a numeric matrix with one row value per
            % row, or a cell of row values
            if isnumeric(Y) || islogical(Y)
                Y = num2cell(double(Y), 2);
            end
            R = obj.encode_rows(Y);
        end
    end

    methods (Access = protected)
        function obj = init_rows(obj, name, row_code_size, count, row_shape)
            obj = obj.init_name(name);
            if ~isempty(count) && ~(isscalar(count) && count >= 1 && count == round(count))
                error("ypea:variable", "%s: count must be a positive integer or empty.", obj.name);
            end
            obj.count = count;
            if isempty(count)
                obj.rows = 1;
            else
                obj.rows = double(count);
            end
            obj.row_code_size = row_code_size;
            obj.code_size = obj.rows * row_code_size;
            obj.row_shape = row_shape;
            if isempty(count)
                obj.shape = row_shape;
            elseif row_shape(1) == 1
                obj.shape = [obj.rows, row_shape(2)];
            else
                obj.shape = [row_shape, obj.rows];
            end
        end

        function rows_of = split_rows(obj, value)
            % the row values of one value, as a cell
            if ~obj.array_valued
                if isempty(obj.count)
                    rows_of = {value};
                else
                    rows_of = cell(obj.rows, 1);
                    for b = 1:obj.rows
                        rows_of{b} = value(b, :);
                    end
                end
            elseif isempty(obj.count)
                rows_of = {value};
            elseif obj.row_shape(1) == 1
                rows_of = cell(obj.rows, 1);
                for b = 1:obj.rows
                    rows_of{b} = value(b, :);
                end
            else
                rows_of = cell(obj.rows, 1);
                for b = 1:obj.rows
                    rows_of{b} = value(:, :, b);
                end
            end
        end
    end

    methods (Static, Hidden)  % public for ypea.internal.Construction
        function codes = ranks_to_codes(order, size_)
            % codes whose stable sort starts with order (1-based indices, one row per block)
            m = size(order, 1);
            k = size(order, 2);
            codes = zeros(m, size_);
            if m == 0
                return
            end
            rows_ = repmat((1:m)', 1, k);
            codes(sub2ind([m, size_], rows_, order)) = repmat(((1:k) - 0.5) / size_, m, 1);
            if k < size_
                % remaining items get larger codes, in index order (a stable sort puts them first)
                used = false(m, size_);
                used(sub2ind([m, size_], rows_, order)) = true;
                [~, by] = sort(used, 2);
                rest = by(:, 1:size_ - k);
                codes(sub2ind([m, size_], repmat((1:m)', 1, size_ - k), rest)) = ...
                    repmat((k + (1:size_ - k) - 0.5) / size_, m, 1);
            end
        end
    end
end
