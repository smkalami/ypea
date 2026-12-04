classdef Space
    %SPACE Tunable settings and the settings left out on purpose.
    %   sp = ypea.tuning.Space(params, fixed)
    %   params is a struct from setting name to ypea.tuning.Param. fixed
    %   (optional) is a struct from setting name to the reason it is not tuned.
    %
    %   sp = ypea.tuning.Space(@ypea.DE) is the built-in space of an algorithm
    %   (also by class name, "ypea.DE", or from an algorithm object). Python
    %   calls this ypea.tuning.space(ypea.DE). MATLAB cannot have a function
    %   space next to the class Space, because Windows file names ignore case.
    %   See ypea.tuning.SPACES for the whole table.
    %
    %   Example:
    %       sp = ypea.tuning.Space(struct("crossover_prob", ypea.tuning.real(0.5, 1), ...
    %                                     "pop_size", ypea.tuning.integer(20, 100)));

    properties (SetAccess = private)
        params = struct()  % struct from setting name to ypea.tuning.Param
        fixed = struct()  % struct from setting name to the reason it is not tuned
    end

    methods
        function obj = Space(params, fixed)
            if nargin == 0
                return
            end
            if isa(params, "function_handle") || isa(params, "ypea.Algorithm") || isstring(params) || ischar(params)
                obj = ypea.tuning.Space.builtin(params);
                return
            end
            ypea.internal.check(isstruct(params) && isscalar(params), ...
                "params must be a struct from setting name to ypea.tuning.Param");
            names = fieldnames(params);
            for k = 1:numel(names)
                ypea.internal.check(isa(params.(names{k}), "ypea.tuning.Param"), ...
                    "params must be a struct from setting name to ypea.tuning.Param");
            end
            obj.params = params;
            if nargin >= 2
                obj.fixed = fixed;
            end
        end

        function s = sample(obj, rng)
            %SAMPLE One setting drawn uniformly from the typical ranges, as a struct.
            s = struct();
            names = fieldnames(obj.params);
            for k = 1:numel(names)
                p = obj.params.(names{k});
                if p.kind == "cat"
                    s.(names{k}) = p.values{rng.index(numel(p.values))};
                else
                    s.(names{k}) = p.from_unit(rng.random());
                end
            end
        end

        function s = neighbor(obj, rng, parent, sigma, probs)
            %NEIGHBOR A setting near parent: numbers from a normal distribution with
            %   standard deviation sigma (in units of the range) truncated to the range,
            %   categories from probs (a struct from name to one probability per value).
            s = struct();
            names = fieldnames(obj.params);
            for k = 1:numel(names)
                name = names{k};
                p = obj.params.(name);
                if p.kind == "cat"
                    s.(name) = p.values{rng.choice(numel(p.values), [1 1], probs.(name))};
                    continue
                end
                mean_ = p.to_unit(parent.(name));
                for t = 1:100  % truncated normal by rejection, accepts about half the draws at worst
                    u = mean_ + sigma * rng.standard_normal();
                    if u >= 0 && u <= 1
                        break
                    end
                end
                s.(name) = p.from_unit(min(max(u, 0), 1));
            end
        end

        function obj = without(obj, names)
            %WITHOUT The space without the settings in names (a string array).
            for k = 1:numel(names)
                if isfield(obj.params, names(k))
                    obj.params = rmfield(obj.params, names(k));
                end
            end
        end
    end

    methods (Static, Access = private)
        function s = builtin(algorithm)
            if isa(algorithm, "function_handle")
                name = string(func2str(algorithm));
            elseif isa(algorithm, "ypea.Algorithm")
                name = string(class(algorithm));
            else
                name = string(algorithm);
            end
            m = ypea.tuning.SPACES();
            if ~isKey(m, name)
                error("ypea:settings", "no built-in space for %s, pass space=ypea.tuning.Space(...)", name);
            end
            s = m(name);
        end
    end
end
