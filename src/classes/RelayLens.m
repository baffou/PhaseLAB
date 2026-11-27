classdef RelayLens  <  handle & matlab.mixin.Copyable
    properties(SetAccess = {?JS,?CGcamera})
        model 
        zoom
        chromatic  logical = false
    end

    properties
        mask     = 0 % presence of a mask in the Fourier space, within the relay lens to crop order 0
    end

    properties(SetAccess = private)
        zoomRange (1,:) {mustBeNumeric} = []  % set only with commercial cameras
    end

    methods

        function obj = RelayLens(var1)
            arguments
                var1 = []
            end
            % RelayLens('VZM300')
            % RelayLens(1.11)
            if nargin==1
                if istext(var1) % RelayLens('VZM300')
                    obj = jsonImport(strcat(var1,'.json'));
                elseif isempty(var1)
                    obj = RelayLens.empty();
                elseif isnumeric(var1) % RelayLens(1.11)
                    obj.model = 'custom';
                    obj.zoom = abs(var1);
                else
                    error('Must be a RelayLens name or a zoom number')
                end
            end

            function obj = jsonImport(jsonFile)
                obj = JS.json2obj(jsonFile);
            end
        end

        function set.zoom(obj,val)
            if ~isempty(obj.zoomRange)
                if val <= max(obj.zoomRange) && val >= min(obj.zoomRange)
                    obj.zoom = val;
                else
                    error('value outside of the permitted zoom range.')
                end
            else
                obj.zoom = abs(val);
            end
        end

        function set.mask(obj,val)
            if val==1 || val==true
                obj.mask=1;
            elseif val==0 || val==false
                obj.mask=0;
            end
        end
    end

end
