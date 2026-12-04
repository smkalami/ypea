classdef (Abstract) Operator < handle
    %OPERATOR Base class of the operators given as crossover= and mutation= settings.
    %   space is "code" (the operator works on whole code batches in [0, 1],
    %   for every variable type) or "native" (it works on the decoded values
    %   of one variable, for the variable classes listed in types).

    properties (SetAccess = protected)
        space = "code"
        types = strings(1, 0)  % class names, for example "ypea.Integer"
    end

    methods
        function s = describe(obj)
            %DESCRIBE The operator and its settings as text.
            s = class(obj);
        end
    end
end
