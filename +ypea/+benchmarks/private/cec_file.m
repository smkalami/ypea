function path = cec_file(suite)
%CEC_FILE Path of the official data of a suite (see NOTICE.md in this folder).
path = fullfile(fileparts(mfilename("fullpath")), suite + ".mat");
end
