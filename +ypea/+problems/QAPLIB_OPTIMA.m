function t = QAPLIB_OPTIMA()
%QAPLIB_OPTIMA Proven optimal values from QAPLIB, by instance name.
%   t = ypea.problems.QAPLIB_OPTIMA() is a containers.Map, for example
%   t("nug12") is 578.
names = ["chr12a", "esc16a", "had12", "nug12", "nug14", "nug15", "scr12", "tai12a"];
values = [9552 68 1652 578 1014 1150 31410 224416];
t = containers.Map(cellstr(names), num2cell(values));
end
