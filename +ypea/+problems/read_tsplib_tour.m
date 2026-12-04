function tour = read_tsplib_tour(path)
%READ_TSPLIB_TOUR Read a TSPLIB tour file (.opt.tour) and return the tour, a row of cities 1 to n.
[~, sections] = parse_tsplib(fileread(path));
tour = sections.TOUR_SECTION;
stop = find(tour == -1, 1);
if ~isempty(stop)
    tour = tour(1:stop - 1);
end
end
