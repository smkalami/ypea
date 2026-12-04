function s = safe_name(name)
%SAFE_NAME A folder name for a label or problem name, valid on Windows, macOS and Linux.
s = regexprep(char(string(name)), '[<>:"/\|?*\x00-\x1f]', '_');
s = regexprep(strtrim(s), '\.+$', '');
if isempty(s)
    s = '_';
end
s = string(s);
end
