function data = read_json(path)
%READ_JSON The data of a JSON file (jsondecode).
data = jsondecode(native2unicode(fileread_bytes(path), "UTF-8"));
end

function b = fileread_bytes(path)
fid = fopen(path, "r");
if fid < 0
    error("ypea:experiment", "Cannot read %s.", path);
end
b = fread(fid, Inf, "*uint8")';
fclose(fid);
end
