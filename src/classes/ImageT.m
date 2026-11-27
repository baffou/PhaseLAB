classdef ImageT   <   ImageMethods

    properties (SetAccess={?ImageMethods})
        TMP  (:,:) double
        HSD  (:,:) double  % W/px
        OPD  (:,:) double
        T    (:,:) double
        zT   (1,1) double = 0
    end

    properties(Dependent)
        Nx
        Ny
    end

    methods

        function obj = ImageT(TMP, H, W, T)
            arguments
                TMP = [] % temperature map
                H = [] % heat source density map
                W = [] % OPD map
                T = [] % transmittance map
            end
            if nargin == 0
                return
            end
            if nargin == 1 % ImageT(n)
                obj = repmat(ImageT(),TMP,1);
                return
            end
            obj.OPD = W;
            obj.TMP = TMP;
            obj.HSD = H;
            obj.T = T;
        end

        function bool = is_empty(obj)
            % return 1 if the object is empty, or if all the properties are empty
            No = numel(obj);
            val = zeros(No,1);
            for io = 1:No
                if isempty(obj(io))
                    val(io) = 1;
                else
                    val(io) = isempty(obj(io).TMP);
                end
            end
            bool = logical(val);
        end


        function val = get.Nx(obj)
            if ~isempty(obj.TMP)
                val = size(obj.TMP,2);
            elseif ~isempty(obj.OPD)
                val = size(obj.OPD,2);
            elseif ~isempty(obj.HSD)
                val = size(obj.HSD,2);
            end
        end

        function val = get.Ny(obj)
            if ~isempty(obj.TMP)
                val = size(obj.TMP,1);
            elseif ~isempty(obj.OPD)
                val = size(obj.OPD,1);
            elseif ~isempty(obj.HSD)
                val = size(obj.HSD,1);
            end
        end

        function set.zT(obj, val)
            if val > 0.001
                warning('Are you sure zT is in [m]?')
            end
            obj.zT = val;
        end

        function figureT(obj)
            dynamicFigure("ph",{obj.OPD},"gb",{obj.HSD},"hot",{obj.TMP},"titles",{"OPD","HSD","TMP"})
            fullwidth
            linkAxes
        end

    end

end