function write_json(path, data)
%WRITE_JSON Write data as JSON, atomically: a temporary file in the same folder, then a move.
path = string(path);
folder = fileparts(path);
if strlength(folder) > 0 && ~isfolder(folder)
    mkdir(folder);
end
tmp = path + "." + string(round(rand * 1e9)) + ".tmp";
fid = fopen(tmp, "w", "n", "UTF-8");
if fid < 0
    error("ypea:experiment", "Cannot write %s.", tmp);
end
try
    fwrite(fid, unicode2native(jsonencode(ypea.internal.plain(data)), "UTF-8"));
    fclose(fid);
    movefile(tmp, path, "f");
catch e
    if fid >= 0 && any(fopen("all") == fid)
        fclose(fid);
    end
    if isfile(tmp)
        delete(tmp);
    end
    rethrow(e);
end
end
