function [spec, sections] = parse_tsplib(text)
% Keywords (a struct of text, upper case names) and sections (a struct of number rows) of a TSPLIB file.
section_names = ["NODE_COORD_SECTION", "EDGE_WEIGHT_SECTION", "DISPLAY_DATA_SECTION", "TOUR_SECTION", ...
    "DEPOT_SECTION", "DEMAND_SECTION", "FIXED_EDGES_SECTION"];
spec = struct();
sections = struct();
current = "";
lines = splitlines(string(text));
for k = 1:numel(lines)
    line = strtrim(lines(k));
    if line == ""
        continue
    end
    parts = split(line, ":");
    head = upper(strtrim(parts(1)));
    if head == "EOF"
        break
    end
    if any(head == section_names)
        current = head;
        if ~isfield(sections, current)
            sections.(current) = zeros(1, 0);
        end
        continue
    end
    tokens = split(line);
    if current ~= "" && ~isnan(str2double(tokens(1)))
        sections.(current) = [sections.(current), str2double(tokens)'];
        continue
    end
    if contains(line, ":")
        current = "";
        spec.(matlab.lang.makeValidName(head)) = strtrim(extractAfter(line, ":"));
    end
end
end
