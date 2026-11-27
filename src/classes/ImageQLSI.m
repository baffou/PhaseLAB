
classdef ImageQLSI   <   ImageMethods

    % Class that defines an experimental image acquired by QLSI

    % author: Guillaume Baffou
    % affiliation: CNRS, Institut Fresnel
    % date: Jul 31, 2019

    %    properties(GetAccess = public, SetAccess = private)
    properties(Dependent)
        T       % Transmittance image
        OPD     % Optical path difference image [m]
        OPDnm   % Optical path difference image [nm]
        DWx     % OPD gradient along x
        DWy     % OPD gradient along y
        Ph      % Phase image
        Nx
        Ny
        E       % sqrt(T)
    end

    properties(Access = public, Hidden)
        T0       % matrix of path
        OPD0
        DWx0
        DWy0
        Interfero Interfero
        % comment
    end

    properties(SetAccess={?Interfero,?ImageT,?Methods})
        ItfFileName
        channel (1,:) char {mustBeMember(channel,{'R','G','0','45','90','135','none'})} = 'none'
    end


    properties(GetAccess = public, SetAccess={?ImageMethods,?ImageT,?Methods})
        TfileName
        OPDfileName
        imageNumber
        folder
        % Microscope, inherited from ImageMethods
        % Illumination = Illumination() % Illumination object
        % processingSoft
    end


    properties(Hidden,SetAccess = {?Methods})
        Fcrops %3-cell FcropParameters object crops{1:3}
        processingSoftware
        avgIm = 1  % the image results from the average of avgIm images, using the plus method
    end

    methods
        function obj = ImageQLSI(INT,OPD,MI,IL,opt)
            % obj = ImageQLSI(INT,OPD,MI,IL,opt)

            arguments
                INT = []     % fileName or Matrix
                OPD = []     % fileName or Matrix
                MI  Microscope = Microscope.empty()
                IL  Illumination = Illumination.empty
                opt.remotePath =[] % path on the computer to save the T and OPD matrices. Used to save space on the RAM
                opt.fileName =[]
                opt.imageNumber =[]
            end

            % if isa(INT,'ImageEM')
            %     Nim = numel(INT);
            %     obj = repmat(ImageQLSI(1),size(INT));
            %     objEM=INT;
            %     for ii = 1:Nim
            %         obj(ii) = ImageQLSI(objEM(ii).T,objEM(ii).OPD,objEM(ii).Microscope,objEM(ii).Illumination);
            %         obj(ii).imageNumber = opt.imageNumber;
            %     end
                

            if nargin==1 %ImageQLSI(n)
                if isnumeric(INT) && numel(INT) == 1
                    n=INT;
                    obj = repmat(ImageQLSI(),n,1);
                    for ii = 1:n % To make sure they are not identical handles
                        obj(ii) = ImageQLSI();
                    end
                else
                    error('wrong input type')
                end
            elseif nargin==0 %ImageQLSI()
            elseif nargin==4 %ImageQLSI(T,OPD,MI,IL)
                if isnumeric(INT) && isnumeric(OPD) % if both are matrices, they should be of the same size
                    if (sum(size(INT)==size(OPD))~=2)
                        size(INT)
                        size(OPD)
                        error('OPD and T images must have the same size.')
                    end
                end

                if ~isempty(opt.remotePath) % remote yes
                    if ischar(INT)
                        obj.T0=INT;
                        obj.TfileName=INT;
                    elseif isnumeric(INT)
                        if isempty(opt.fileName)
                            error('A filename must be specified')
                        end
                        obj.T0=[opt.remotePath '/' opt.fileName '_T.txt'];
                        obj.TfileName=obj.T0;
                        obj.T0
                        writematrix(single(INT),obj.T0)
                    end

                    if ischar(OPD)
                        obj.OPD0=OPD;
                        obj.OPDfileName=OPD;
                    elseif isnumeric(OPD)
                        if isempty(opt.fileName)
                            error('A filename must be specified')
                        end
                        obj.OPD0=[opt.remotePath '/' opt.fileName '_OPD.txt'];
                        writematrix(single(OPD),obj.OPD0)
                        obj.OPDfileName=obj.OPD0;
                    end

                else % no remote
                    if ischar(INT)
                        obj.T0 = readmatrix(INT);
                        obj.TfileName=INT;
                    elseif isnumeric(INT)
                        obj.T0=INT;
                    else
                        error('wrong input')
                    end

                    if ischar(OPD)
                        obj.OPD0 = readmatrix(OPD);
                        obj.OPDfileName=OPD;
                    elseif isnumeric(OPD)
                        obj.OPD0=OPD;
                    else
                        error('wrong input')
                    end
                end
                obj.Illumination = IL;
                obj.Microscope = MI;

            else
                error('Not the proper number of inputs')
            end
        end

        function obj2 = highPassFilter(obj,nCrop)
            arguments
                obj
                nCrop double = 10
            end
            if nargout
                obj2=copy(obj);
            else
                obj2=obj;
            end
            for io=1:numel(obj)
                obj2(io).OPD = highPassFilter(obj(io).OPD,nCrop);
            end

        end

        function obj2 = lowPassFilter(obj,nCrop)
            arguments
                obj
                nCrop double = 10
            end
            if nargout
                obj2=copy(obj);
            else
                obj2=obj;
            end
            for io=1:numel(obj)
                obj2(io).OPD = lowPassFilter(obj(io).OPD,nCrop);
            end

        end

        function obj2 = smooth(obj,nCrop)
            arguments
                obj
                nCrop double = 10
            end
            if nargout
                obj2=copy(obj);
            else
                obj2=obj;
            end
            for io=1:numel(obj)
                obj2(io).OPD = lowPassFilter(obj(io).OPD,nCrop);
            end

        end

        function obj2 = ZernikeRemove(obj,n,m,r0)
            if nargout
                obj2=copy(obj);
            else
                obj2=obj;
            end

            if nargin==1
                n = 1;
                m = 1;
            end
            if nargin==2 % if only n specified, remove all the Zernike polynoms up to n

                for ii = 1:n
                    for jj = 1:ii
                        m = mod(ii,2)+2*(jj-1);
                        obj2.OPD = ZernikeRemoval(obj.OPD,ii,m);
                    end
                end

            end
            if nargin==4
                obj2.OPD = ZernikeRemoval(obj.OPD,n,m,r0);
            else
                obj2.OPD = ZernikeRemoval(obj.OPD,n,m);
            end
            %obj.OPD = ZernikeRemoval(obj.OPD,n,m);

        end

        function [objList2,params] = untilt(objList,opt)
            arguments
                objList
                % parameters for boxSelection()
                opt.xy1 = []
                opt.xy2 = []
                opt.Center = 'Auto' % 'Auto', 'Manual' or [x, y]
                opt.Size = 'Auto' % 'Auto', 'Manual', d or [dx, dy]
                opt.twoPoints logical = false
                opt.params double = double.empty() % = [x1, x2, y1, y2]
                opt.shape char {mustBeMember(opt.shape,{'square','rectangle','Square','Rectangle'})}= 'square'
                opt.app matlab.apps.AppBase = PhaseLABgui.empty()
                opt.all (1,1) = false % apply the same crop to all the images
            end

            if nargout
                objList2=copy(objList);
            else
                objList2=objList;
            end

            sizeIm = [0 0]; 
            for io = 1:numel(objList2)
                if sum(sizeIm ~= size(objList2(io).OPD)) % if the size of the image is not the same as the previous one
                    if isempty(opt.params)
                        if numel(objList2)>1
                            opt.imNumber = io;
                        end
                        if ~isempty(opt.app)
                            boxObj = opt.app;
                        else
                            boxObj = objList2;
                        end

                        [x1, x2, y1, y2] = boxSelection(boxObj,'xy1',opt.xy1, ...
                                                            'xy2',opt.xy2, ...
                                                            'Center',opt.Center, ...
                                                            'Size',opt.Size, ...
                                                            'twoPoints',opt.twoPoints, ...
                                                            'params',opt.params, ...
                                                            'shape',opt.shape);
                        params=[x1, x2, y1, y2];
                    else
                        x1 = opt.params(1);
                        x2 = opt.params(2);
                        y1 = opt.params(3);
                        y2 = opt.params(4);
                        params=opt.params;
                    end
                    if opt.all
                        opt.params = [x1, x2, y1, y2];
                    end

                end

                %sizeIm = size(obj(io).OPD);

                %obj(io).OPD = obj(io).OPD-offsetFunction(obj(io).OPD(y1:y2,x1:x2));

                OPDc = objList(io).OPD(y1:y2,x1:x2);
                mc = mean(OPDc(:));
                [Nyc,Nxc] = size(OPDc);
                [X,Y] = meshgrid(1:Nxc,1:Nyc);
                X = X-mean(X(:));
                Y = Y-mean(Y(:));
                X = X/sqrt(mean(X(:).*X(:)));
                Y = Y/sqrt(mean(Y(:).*Y(:)));
                mx = mean(mean(OPDc.*X));
                my = mean(mean(OPDc.*Y));

                Xm = max(X(:));
                Ym = max(Y(:));
                [Ny0,Nx0] = size(objList(io).OPD);
                [X0, Y0] = meshgrid(1:Nx0,1:Ny0);
                X0 = X0-mean(X0(:));
                Y0 = Y0-mean(Y0(:));
                X0 = X0/max(X0(:));
                Y0 = Y0/max(Y0(:));
                X0 = X0*Nx0/Nxc*Xm;
                Y0 = Y0*Ny0/Nyc*Ym;
                objList2(io).OPD = objList(io).OPD-mx*X0-my*Y0-mc;

            end


            
            if ~isempty(opt.app)
                opt.app.updateImages()
            end
        


        end

        function IMout = mean(IM,opt)
            arguments
                IM
                opt.Tsum logical = false
            end
            % computes the average image of a list of ImageQLSI objects.
            if numel(IM) == 1
                IMout = copy(IM);
                return
            end

            Nim = size(IM,1);
            No = size(IM,2);
            if Nim == 1 % transform into column vector
                IMout = mean(IM');
                return
            end
            IMout = ImageQLSI(No)';
            for io = 1:No
                OPDsum = 0;
                intsum = 0;
                DWxsum = 0;
                DWysum = 0;
                for ii = 1:Nim
                    intsum = intsum+IM(ii,io).T;
                    OPDsum = OPDsum+IM(ii,io).OPD;
                    DWxsum = DWxsum+IM(ii,io).DWx;
                    DWysum = DWysum+IM(ii,io).DWy;
                end
                if opt.Tsum % sum the intensities in case QLSIprocess was used with the option Tnormalisation='subtraction'
                    INT = intsum;
                else
                    INT = intsum/Nim;
                end
                OPDn = OPDsum/Nim;
                DWxn = DWxsum/Nim;
                DWyn = DWysum/Nim;
                IMout(io) = ImageQLSI(INT,OPDn,IM(1).Microscope,IM(1).Illumination);
                IMout(io).DWx0 = DWxn;
                IMout(io).DWy0 = DWyn;
                IMout(io).Microscope = IM(1,io).Microscope;
                IMout(io).pxSizeCorrection = IM(1,io).pxSizeCorrection;
                IMout(io).binningFactor = IM(1,io).binningFactor;
                IMout(io).TfileName = 'Average images';
                IMout(io).OPDfileName = 'Average images';
            end
        end

        function objList2 = square(objList)
            if nargout
                objList2=copy(objList);
            else
                objList2=objList;
            end
            No = numel(objList);
            for io = 1:No
                Npx = min(objList(io).Nx,objList(io).Ny);
                x1 = objList(io).Nx/2+1-Npx/2;
                x2 = objList(io).Nx/2  +Npx/2;
                y1 = objList(io).Ny/2+1-Npx/2;
                y2 = objList(io).Ny/2  +Npx/2;
                objList2(io).T = objList(io).T(y1:y2,x1:x2);
                objList2(io).OPD = objList(io).OPD(y1:y2,x1:x2);
            end

        end

        function obj = setFcrops(obj,crops)
            if ~numel(crops)==3
                error('cropping parameters must be a 3-cell array.')
            end
            c1 = crops(1);
            c2 = crops(2);
            c3 = crops(3);
            if isa(c1,'FcropParameters') && isa(c2,'FcropParameters') && isa(c3,'FcropParameters')
                obj.Fcrops = [c1; c2; c3];
            else
                error('not FcropParameters objects')
            end

        end

        function obj2 = binning(obj,n)
            arguments
                obj
                n {mustBeInteger,mustBeGreaterThan(n,1),mustBeLessThan(n,5)} = 3
            end
            if nargout
                obj2=copy(obj);
            else
                obj2=obj;
            end
            if n == 3
                binningFunc = @binning3x3;
            elseif n == 2
                binningFunc = @binning2x2;
            elseif n == 4
                binningFunc = @binning4x4;
            else
                error('not a proper binning dimension. Should be 2 or 3.')
            end
            for ii = 1:numel(obj)
                imT = binningFunc(obj(ii).T);
                imOPD = binningFunc(obj(ii).OPD);
                obj2(ii).T = imT;
                obj2(ii).OPD = imOPD;
                if ~isempty(obj(ii).DWx0)
                    imDWx = binningFunc(obj(ii).DWx);
                    imDWy = binningFunc(obj(ii).DWy);
                    obj2(ii).DWx0 = imDWx;
                    obj2(ii).DWy0 = imDWy;
                end
                obj2(ii).binningFactor = obj2(ii).binningFactor * n;
            end


        end

        function obj = setProcessingSoftware(obj,name)
            if ~ischar(name)
                error('The processing software must be a string')
            end
            switch name
                case {'PHAST','Phast'}
                    obj.processingSoftware = 'PHAST';
                case {'SID4BIO','Sid4Bio','SID4Bio','Sid4BIO'}
                    obj.processingSoftware = 'Sid4Bio';
                case {'PhaseLab','PhaseLAB'}
                    obj.processingSoftware = 'PhaseLAB';
                otherwise
                    error('This software name is not known')
            end

        end

        function obj = cancelGradients(obj)
            No = numel(obj);
            for io = 1:No
                obj(io).DWx0 = [];
                obj(io).DWy0 = [];
            end
        end

        function [objOut, params] = level0(obj0,val,opt)
            % applies an offset to an image so that the average value of th
            % selected area is zero (or opt.value).
            arguments
                obj0
                val = 0 % if val ≠ 0, subtract this value, discarding all the Name Value parameters
                opt.method (1,:) char {mustBeMember(opt.method,{'mean','average','median','boundaryMedian','histogramMode','histo'})}= 'mean'
                % parameters for boxSelection()
                opt.xy1 = []
                opt.xy2 = []
                opt.Center = 'Auto' % 'Auto', 'Manual' or [x, y]
                opt.Size = 'Auto' % 'Auto', 'Manual', d or [dx, dy]
                opt.twoPoints logical = false
                opt.params double = double.empty() % = [x1, x2, y1, y2]
                opt.shape char {mustBeMember(opt.shape,{'square','rectangle','Square','Rectangle'})}= 'Rectangle'
                opt.app matlab.apps.AppBase = PhaseLABgui.empty()
                opt.value (1,1) double = 0 % in case the value should be different from zero
            end

            if nargout
                obj=copy(obj0);
            else
                obj=obj0;
            end

            sizeIm = [0 0]; 
            obj = obj'; % just to treat ip before io, so that is the size of the image changes at some point, it does not do in in the middle of an ip.
            for io = 1:numel(obj)
                if ~isempty(opt.app)
                    opt.app.displayMessage(io+"/"+numel(obj),"color",opt.app.warnColor)
                end
                if val ~= 0
                    obj(io).OPD = obj(io).OPD - val;
                else
                    if sum(sizeIm ~= size(obj(io).OPD)) % if the size of the image is not the same as the previous one
                        if isempty(opt.params)
                            if numel(obj)>1
                                opt.imNumber = io;
                            end
                            if ~isempty(opt.app)
                                boxObj = opt.app;
                            else
                                boxObj = obj;
                            end
    
                            [x1, x2, y1, y2] = boxSelection(boxObj,'xy1',opt.xy1, ...
                                                                'xy2',opt.xy2, ...
                                                                'Center',opt.Center, ...
                                                                'Size',opt.Size, ...
                                                                'twoPoints',opt.twoPoints, ...
                                                                'params',opt.params, ...
                                                                'shape',opt.shape);
                            params=[x1, x2, y1, y2];
                        else
                            x1 = round(opt.params(1));
                            x2 = round(opt.params(2));
                            y1 = round(opt.params(3));
                            y2 = round(opt.params(4));
                            params=opt.params;
                        end
                    end
    
                    sizeIm = size(obj(io).OPD);
    
                    if strcmpi(opt.method,'mean') || strcmpi(opt.method,'average')
                        offsetFunction = @(im) mean(im(:));
                    elseif strcmpi(opt.method,'median')
                        offsetFunction = @(im) median(im(:));
                    elseif strcmpi(opt.method,'boundaryMedian')
                        offsetFunction = @(im) boundaryMedian(im);
                    elseif strcmpi(opt.method,'histogramMode') || strcmpi(opt.method,'histo')
                        offsetFunction = @(im) histrogramMode(im);
                    else
                        error('unkown option')
                    end
    
                    obj(io).OPD = obj(io).OPD - offsetFunction(obj(io).OPD(y1:y2,x1:x2)) + opt.value;
                    %if ~isempty(opt.app)
                    %    opt.app.updateImages()
                    %end
                    if nargout
                        objOut=obj0;
                    end
                end
            end

            function val = boundaryMedian(im)
                top=im(end,:);
                bottom=im(1,:);
                left=im(2:end-1,1);
                right=im(2:end-1,end);
                bound=[top(:);bottom(:);left(:);right(:)];
                val = median(bound);
            end

            function val = histrogramMode(im)
                % histogram
                [N, edges] = histcounts(im(:), 512);   % 512 bins
                
                % pic index
                [~, idx] = max(N);
                
                % associated value
                binCenters = (edges(1:end-1) + edges(2:end)) / 2;
                val = binCenters(idx);
            end

        end        

        function [objOut, params] = normT(obj0,val,opt)
            % normalizes by a factor the T image so that the average value of
            % the selected area is 1.
            % T -> T/val
            arguments
                obj0
                val = 0 % normalization by a number, all the Name Value are ignored if val ≠ 0 
                opt.method (1,:) char {mustBeMember(opt.method,{'mean','average','median','boundaryMedian'})}= 'mean'
                % parameters for boxSelection()
                opt.xy1 = []
                opt.xy2 = []
                opt.Center = 'Auto' % 'Auto', 'Manual' or [x, y]
                opt.Size = 'Auto' % 'Auto', 'Manual', d or [dx, dy]
                opt.twoPoints logical = false
                opt.params double = double.empty() % = [x1, x2, y1, y2]
                opt.shape char {mustBeMember(opt.shape,{'square','rectangle','Square','Rectangle'})}= 'Rectangle'
                opt.app matlab.apps.AppBase = PhaseLABgui.empty()
            end

            if nargout
                obj=copy(obj0);
            else
                obj=obj0;
            end

            sizeIm = [0 0]; 
            for io = 1:numel(obj)
                if ~isempty(opt.app)
                    opt.app.displayMessage(io+"/"+numel(obj),"color",opt.app.warnColor)
                end

                if val ~= 0 % normalization by a number, not by a box
                    obj(io).T = obj(io).T/val;
                else

                    if sum(sizeIm ~= size(obj(io).OPD)) % if the size of the image is not the same as the previous one
                        if isempty(opt.params)
                            if numel(obj)>1
                                opt.imNumber = io;
                            end
                            if ~isempty(opt.app)
                                boxObj = opt.app;
                            else
                                boxObj = obj;
                            end
    
                            [x1, x2, y1, y2] = boxSelection(boxObj,'xy1',opt.xy1, ...
                                                                'xy2',opt.xy2, ...
                                                                'Center',opt.Center, ...
                                                                'Size',opt.Size, ...
                                                                'twoPoints',opt.twoPoints, ...
                                                                'params',opt.params, ...
                                                                'shape',opt.shape, ...
                                                                'axes','Right');
                            params=[x1, x2, y1, y2];
                        else
                            x1 = opt.params(1);
                            x2 = opt.params(2);
                            y1 = opt.params(3);
                            y2 = opt.params(4);
                            params=opt.params;
                        end
                    end
    
                    sizeIm = size(obj(io).OPD);
    
                    if strcmpi(opt.method,'mean') || strcmpi(opt.method,'average')
                        normFunction = @(im) mean(im(:));
                    elseif strcmpi(opt.method,'median')
                        normFunction = @(im) median(im(:));
                    elseif strcmpi(opt.method,'boundaryMedian')
                        normFunction = @(im) boundaryMedian(im);
                    else
                        error('unkown option')
                    end
    
                    obj(io).T = obj(io).T/normFunction(obj(io).T(y1:y2,x1:x2));
                    % if ~isempty(opt.app)
                    %     opt.app.updateImages()
                    % end
                end
            end

            if nargout
                objOut=obj;
            end


            function val = boundaryMedian(im)
                top=im(end,:);
                bottom=im(1,:);
                left=im(2:end-1,1);
                right=im(2:end-1,end);
                bound=[top(:);bottom(:);left(:);right(:)];
                val = median(bound);
            end
        end        

        function IMout = plus(IM1,IM2)

            avg1 = IM1.avgIm;
            avg2 = IM1.avgIm;
            
            val0 = IM1.OPD.*IM1.T*avg1 + IM2.OPD.*IM2.T*avg2;% weighted average of the phase images
            OPDout = val0./(IM1.T*avg1 + IM2.T*avg2);
            Tout = (IM1.T*avg1+IM2.T*avg2)/(avg1+avg2);
            IMout = copy(IM1);
            IMout.OPD0 = OPDout;
            IMout.T0 = Tout;
            IMout.avgIm = avg1 + avg2;

            if ~isempty(IM1.DWx)
                val0       = IM1.DWx.*IM1.T*avg1 + IM2.DWx.*IM2.T*avg2;
                IMout.DWx0 = val0 ./ (IM1.T*avg1 + IM2.T*avg2);

                val0       = IM1.DWy.*IM1.T*avg1 + IM2.DWy.*IM2.T*avg2;
                IMout.DWy0 = val0 ./ (IM1.T*avg1+IM2.T*avg2);
            end                

        end

        function obj = rot90(obj0,k)
            % rotate the images of the object by k*90°
            arguments
                obj0
                k {mustBeInteger(k)} = 1
            end

            if nargout
                obj=copy(obj0);
            else
                obj=obj0;
            end

            if isnumeric(obj0(1).T0)
                for io=1:numel(obj0)
                    obj(io).T0=rot90(obj0(io).T0,k);
                    obj(io).OPD0=rot90(obj0(io).OPD0,k);
                    obj(io).DWx0=rot90(obj0(io).DWx0,k);
                    obj(io).DWy0=rot90(obj0(io).DWy0,k);
                end
            else
                error('A ImageQLSI object cannot be rotated if it is remote.')
            end

            if size(obj0,2) == 4
                % if polar
                obj = obj0(:,[2,4;1,3]);
            elseif size(obj0,2) == 2
                % if color image
                obj = obj0(:,[2,1]);
            end
        end            
    
        function obj = flipud(obj0)
            % Mirror image with an horizontal mirror

            if nargout
                obj=copy(obj0);
            else
                obj=obj0;
            end

            if isnumeric(obj0(1).T0)
                for io=1:numel(obj0)
                    obj(io).T0  =obj0(io).T0(end:-1:1,:);
                    obj(io).OPD0=obj0(io).OPD0(end:-1:1,:);
                    obj(io).DWx0=obj0(io).DWx0(end:-1:1,:);
                    obj(io).DWy0=obj0(io).DWy0(end:-1:1,:);
                end
            else
                error('A ImageQLSI object cannot be rotated if it is remote.')
            end

        end            
    
        function obj = fliplr(obj0)
            % Mirror image with an horizontal mirror

            if nargout
                obj=copy(obj0);
            else
                obj=obj0;
            end

            if isnumeric(obj0(1).T0)
                for io=1:numel(obj0)
                    obj(io).T0  =obj0(io).T0(:,end:-1:1);
                    obj(io).OPD0=obj0(io).OPD0(:,end:-1:1);
                    obj(io).DWx0=obj0(io).DWx0(:,end:-1:1);
                    obj(io).DWy0=obj0(io).DWy0(:,end:-1:1);
                end
            else
                error('A ImageQLSI object cannot be rotated if it is remote.')
            end

        end    

        function val = gradients(obj)
            val = obj.DWnorm;
        end

        function IMout = propagation(IM, z, opt)
            % numerical propagation over the distance z
            arguments
                IM
                z      {mustBeNumeric}
                opt.n  {mustBeNumeric} = [] % refractive index of the propagation medium
            
                opt.dx {mustBeNumeric} = 0 % dx and dy shift the phase of the image by dx and dy pixels
                opt.dy {mustBeNumeric} = 0 %  (not necessarily integers)
            end

            if nargout
                IMout=copy(IM);
            else
                IMout=IM;
            end

            No = numel(IM);
            for io = 1:No
                if isempty(opt.n)
                    n = IM(io).Illumination.Medium.nS;
                else
                    n = opt.n;
                end
                image=sqrt(IM(io).T).*exp(1i*IM(io).Ph);
                [~, Pha, Int]=propagation0(image,IM(io).pxSize,IM(io).Illumination.lambda,z,'n',n,'dx',opt.dx,'dy',opt.dy);
                [~, Pha0]=propagation0(image*0+1,IM(io).pxSize,IM(io).Illumination.lambda,z,'n',n,'dx',opt.dx,'dy',opt.dy);
    
                IMout(io).T0 = Int;
                IMout(io).OPD0 = (Pha-Pha0)*IM(io).Illumination.lambda/(2*pi);
            end
        end

        function val = DWnorm(obj)
            if isempty(obj.DWx)
                error('The gradients have not been calculated upon using QLSIprocess. Please use the option saveGradients=1')
            end
            val = sqrt(obj.DWx.^2 + obj.DWy.^2);
        end

        function val = D2Wnorm(obj)
            if isempty(obj.DWx)
                error('The image gradients are not saved during the wavefront retrieval algo.')
            end
            dxDWx  = imgradientxy(obj.DWx);
            [~, dyDWy] = imgradientxy(obj.DWy);
            val = sqrt(dxDWx.^2+dyDWy.^2);
        end

        function val = PDCM(obj)
            dxDWy  = imgradientxy(obj.DWy);
            [~, dyDWx] = imgradientxy(obj.DWx);
            val = imgaussfilt(dxDWy-dyDWx,3);
        end

        function PDCMdisplay(obj,hfig)
            % plots horizontal and vertical cross cuts.
            if nargin==1
                hfig = obj.figure();
            else
                figure(hfig)
                %if ~strcmp(hfig.UserData{2},'px') % force the unit to be px in case it is µm
                %    figure_callback(hfig,obj,'px',hfig.UserData{3},hfig.UserData{4},str2double(get(hfig.UserData{8}.UIk,'String')),hfig.UserData{8})
                %end
            end
            Image1handle = hfig.UserData{7}(1).Children;
            if isempty(hfig.UserData{5}.DWx)
                error('DWx and DWy where not saved. Use the option saveGradients = true with QLSIprocess.')
            end
            PDCM = hfig.UserData{5}.PDCM;
            Image1handle.CData = PDCM;
            minval = min(PDCM(:));
            maxval = max(PDCM(:));
            clim(hfig.UserData{7}(1),[minval maxval])

        end

        function [objList2,mask0] = removeFringes(objList,opt)
            arguments
                objList
                opt.mask
                opt.props {mustBeMember(opt.props,{'OPD','T'})} = 'OPD'
            end

            prop = string(opt.props);

            No = numel(objList);
            
            if nargout
                objList2 = copy(objList);
            else
                objList2 = objList;
            end

            io = 1;
            obj = objList(io);

            if nargin == 1
                [objList2(io).(prop+0), mask0] = removeFringes0(obj.(prop));
            else % mask specified
                objList2(io).(prop+0) = removeFringes0(obj.(prop),opt.mask);
                mask0 = opt.mask;
            end

            for io = 2:No
                obj = objList(io);
                objList2(io).(prop+0) = removeFringes0(obj.(prop),mask0);
            end
        end

        function objList2 = makeEvenNpx(objList)
            No = numel(objList);
            if nargout
                objList2 = copy(objList);
            else
                objList2 = objList;
            end

            for io = 1:No
                objList2(io).OPD0 = makeEvenNpx0(objList(io).OPD);
                objList2(io).T0 = makeEvenNpx0(objList(io).T);
                if ~isempty(objList(io).DWx0)
                    objList2(io).DWx0 = makeEvenNpx0(objList(io).DWx);
                    objList2(io).DWy0 = makeEvenNpx0(objList(io).DWy);
                end
            end
        end

        function [objT, GreenFunction, GreenT_z0] = TMPprocess(obj,Med,opt)

            arguments
                obj             ImageQLSI
                Med             MediumT
                opt.g           (1,1) double   = 1
                opt.nLoop       (1,1) double   = 1
                opt.alpha       (1,1) double   = 1e-5
                opt.smoothing   (1,1) double   = 0
                opt.imExpander  (1,1) logical  = true
                opt.T0          (1,1) double   = 22
                opt.zT          (1,1) double   = 0
                opt.GreenOPD    (:,:) double   = []
                opt.GreenT_z0   (:,:) double   = []
                opt.GreenT_3D   (:,:,:) double = []
            end

            No = numel(obj);
            objT = repmat(ImageT(),No,1);

            for io = 1:No
                try
                    [tmp, hsd, GreenFunction,GreenT_z0] = opd2tmp0bis(obj(io).OPD,obj(io).Microscope,Med,'g',opt.g,'nLoop',...
                        opt.nLoop,'alpha',opt.alpha,'smoothing',opt.smoothing,...
                        'imExpander',opt.imExpander,'T0',opt.T0,'zT',opt.zT, ...
                        'GreenOPD',opt.GreenOPD, ...
                        'GreenT_z0', opt.GreenT_z0, ...
                        'GreenT_3D', opt.GreenT_3D, ...
                        'pxSize',obj(io).pxSize);
                    objT(io) = ImageT(tmp, hsd, obj(io).OPD, obj(io).T);
                    objT(io).Microscope = obj(io).Microscope;
                    objT(io).Illumination = obj(io).Illumination;
                    objT(io).pxSizeCorrection = obj(io).pxSizeCorrection;
                catch
                    warning("image "+io+" not computed. Either too large or computation diverges")
                    Nx0 = obj(io).Nx;
                    Ny0 = obj(io).Ny;
                    objT(io) = ImageT(NaN(Ny0,Nx0), NaN(Ny0,Nx0), obj(io).OPD, obj(io).T);
                    objT(io).Microscope = obj(io).Microscope;
                    objT(io).Illumination = obj(io).Illumination;
                    objT(io).pxSizeCorrection = obj(io).pxSizeCorrection;
                end
            end
        end

        function obj2List = download(objList)
            No=numel(objList);
            obj2List=ImageQLSI(No);
            for io = 1:No
                obj2List(io) = copy(objList(io));
                obj2List(io).T0 = objList(io).T;
                obj2List(io).OPD0 = objList(io).OPD;
                %obj2List(io).DWx0=objList(io).DWx;
                %obj2List(io).DWy=objList(io).DWy;
            end
        end

        function IMout = ImageEM(IM,IMref,opt)
            % converts a polarization resolved, experimental set of QLSI
            % images into a ImageEM object.
            arguments
                IM (:,4) ImageQLSI
                IMref = []
                opt.ph = 1 % phase correction, just to test a misdetermination of the grating camera distance
                opt.pointingToIM (1,1) logical = true
            end

            Nim = size(IM,1);
            IMout = ImageEM(n=Nim);


            for ii = 1:Nim
                if opt.pointingToIM
                    IMout(ii) = ImageEM();
                    IMout(ii).IM = IM(ii,:);
                    IMout(ii).Microscope = IM(ii,1).Microscope;
                    IMout(ii).Illumination = IM(ii,1).Illumination;
                    IMout(ii).pxSizeCorrection = IM(ii,1).pxSizeCorrection;
                    IMout(ii).binningFactor = IM(ii,1).binningFactor;
                else
                    % ref field
                    if IM(ii,1).Illumination.S3<0  % right
                        hand = 1i;
                    elseif IM(ii,1).Illumination.S3>0  % left
                        hand = -1i;
                    else
                        hand = 1;
                        if isempty(IMref)
                            warning('Illumination with linear polarization considered')
                        end
                    end
                    Ex =      IM(ii,1).E.*exp(1i*IM(ii,1).Ph*opt.ph) * norm(IM(1).Illumination.polar(1));
                    Ey = hand*IM(ii,3).E.*exp(1i*IM(ii,3).Ph*opt.ph) * norm(IM(1).Illumination.polar(1)); % Assumes here a given handedness, but could be the opposite
                    Ez = Ey*0;
                    if isempty(IMref)
                        IMout(ii) = ImageEM(Ex, Ey, Ez, [1,hand,0]/sqrt(2));
                    else
                        dphx = exp(1i*angle(IMref.Ex));
                        dphy = exp(1i*angle(IMref.Ey));
                        IMout(ii) = ImageEM(Ex.*dphx./abs(IMref.Ex), Ey.*dphy./abs(IMref.Ex), Ez, IMref.Ex, IMref.Ey, IMref.Ez); % multiply by the Eref because each image has been normalized so that the phase is close to zero in average on each image, even with a ciruclar polarization.
                    end
                end
                IMout(ii).Microscope = IM(ii,1).Microscope;
                IMout(ii).Illumination = IM(ii,1).Illumination;
                IMout(ii).pxSizeCorrection = IM(ii,1).pxSizeCorrection;
                IMout(ii).binningFactor = IM(ii,1).binningFactor;
            end
        end

        function bool = is_empty(obj)
            % return 1 if the object is empty, or if all the properties are empty
            No = numel(obj);
            val = zeros(No,1);
            for io = 1:No
                if isempty(obj(io))
                    val(io) = 1;
                else
                    val(io) = isempty(obj(io).OPD);
                end
            end
            bool = logical(val);
        end

        function save(objList,folder,varargin)
            % save T and/or OPD images as jpg and txt images
            % IM.save('_postprocess')  save only the OPD image
            % IM.save('_postprocess','OPD')
            % IM.save('_postprocess','T')
            % IM.save('_postprocess','T','OPD')
            Nim=numel(objList);
            if ~strcmp(folder(end),'/')
                folder = [folder '/'];
            end
            if nargin ==2
                varargin{1}='OPD';
            end
            for ia = 1:numel(varargin)
                type = varargin{ia}; % 'OPD' or 'T'
                for io = 1:Nim
                    clear imName
                    % Automatic definition of the name of the file
                    if ~isempty(objList(io).OPDfileName)
                        imName = objList(io).OPDfileName;
                    elseif ~isempty(objList(io).ItfFileName)
                        imName = [type '_' objList(io).ItfFileName];
                    elseif ~isempty(objList(io).imageNumber)
                        imName = [type '_' textkkk(objList(io).imageNumber)];
                    else
                        imName = [type '_' textkkk(io)];
                    end
                    imName = removeExtension(imName);
                    imNamejpg = [imName '.jpg'];
                    if strcmpi(varargin{ia},'T')
                        colorM=gray;
                    else
                        colorM=phase1024(256);
                    end
                    imwrite(ImageQLSI.im2int8(objList(io).(type)),colorM,[folder imNamejpg])
                    disp(imNamejpg)
                    imNametxt = [imName '.txt'];
                    writematrix(objList(io).(type),[folder imNametxt])
                    disp(imNametxt)
                end
                %end


            end



        end

        function write(obj,obj_in)
            Methods.obj2obj(obj,obj_in)
        end

        function pIM = ImagePolar(obj)
            arguments
                obj (:,4) ImageQLSI
            end
            pIM = ImageQLSIpolar(obj);

        end
        function J = im2J(obj1,obj2,selection)
            arguments
                obj1 (:,4) ImageQLSI % LCP incident polar
                obj2 (:,4) ImageQLSI % RCP incident polar
                selection {mustBeMember(selection,{'13','24','1234'})} = '1234'
            end
            Nim = size(obj1,1);
            Nim2 = size(obj2,1);
            if Nim ~= Nim2
                error('The two inputs should have the same number of elements')
            end
            J = ImageJonesMatrix(Nim);
            for ii = 1:Nim
                J(ii) = IM_to_J(obj1(ii,:),obj2(ii,:),selection);      
            end
        end



        % set/get methods
        
        function val = get.Nx(obj)
            val = size(obj.OPD,2);
        end

        function val = get.Ny(obj)
            val = size(obj.OPD,1);
        end

        function val = get.T(obj)

            if isnumeric(obj.T0) % T is a matrix
                val=obj.T0;
            elseif ischar(obj.T0) % T is a path/fileName
                val=readmatrix(obj.T0);
            else
                error('not a proper input')
            end
        end

        function val = get.E(obj)
            val = sqrt(obj.T);
        end

        function set.T(obj,val)
            if isnumeric(val) % input is a matrix
                if isnumeric(obj.T0)
                    obj.T0=val;
                elseif ischar(obj.T0) % overwrite the file
                    warning(['file overwriting!: ' obj.T0])
                    writematrix(single(val),obj.T0)
                end
            elseif ischar(val) % input is a file name
                if ischar(obj.T0) % target already a file name
                    obj.T0=val;
                elseif isnumeric(obj.T0) % target a matrix
                    obj.T0=readmatrix(val);
                end
            end
        end

        function val = get.OPD(obj)

            if isnumeric(obj.OPD0) % T is a matrix
                val=obj.OPD0;
            elseif ischar(obj.OPD0) % T is a path/fileName
                val=readmatrix(obj.OPD0);
            else
                error('not a proper input')
            end
        end

        function val = get.OPDnm(obj)

            if isnumeric(obj.OPD0) % T is a matrix
                val=obj.OPD0*1e9;
            elseif ischar(obj.OPD0) % T is a path/fileName
                val=readmatrix(obj.OPD0)*1e9;
            else
                error('not a proper input')
            end
        end

        function val = get.DWx(obj)
            % Returns the OPD gradient along x
            if isempty(obj.DWx0)
                if isempty(obj.OPD)
                    val = [];
                    return
                end
                val = ( obj.OPD - obj.OPD(1:end,[end 1:end-1]) ) / obj.pxSize;
                % imgradientxy(I) does not work properly. Gives a weird results...
            else
                val = obj.DWx0;
            end
        end

        function val = get.DWy(obj)
            % Returns the OPD gradient along y
            if isempty(obj.DWy0)
                val = ( obj.OPD - obj.OPD([end 1:end-1], 1:end) ) / obj.pxSize;
            else
                val = obj.DWy0;
            end
        end

        function set.OPD(obj,val)
            if isnumeric(val) % input is a matrix
                if isnumeric(obj.OPD0)
                    obj.OPD0=val;
                elseif ischar(obj.OPD0) % overwrite the file
                    warning(['file overwriting!: ' obj.OPD0])
                    writematrix(single(val),obj.OPD0)
                end
            elseif ischar(val) % input is a file name
                if ischar(obj.OPD0) % target already a file name
                    obj.OPD0=val;
                elseif isnumeric(obj.OPD0) % target a matrix
                    obj.OPD0=readmatrix(val);
                end
            end
        end

        function set.OPDnm(obj,val)
            if isnumeric(val) % input is a matrix
                if isnumeric(obj.OPD0)
                    obj.OPD0=val*1e-9;
                elseif ischar(obj.OPD0) % overwrite the file
                    warning(['file overwriting!: ' obj.OPD0])
                    writematrix(single(val),obj.OPD0*1e-9)
                end
            elseif ischar(val) % input is a file name
                if ischar(obj.OPD0) % target already a file name
                    obj.OPD0=val*1e-9;
                elseif isnumeric(obj.OPD0) % target a matrix
                    obj.OPD0=readmatrix(val)*1e-9;
                end
            end
        end

        function val = get.Ph(obj)
            val = 2*pi/obj.lambda*obj.OPD;
        end



    end

    methods(Static)
        function im0 = im2int8(im)
            img=imgaussfilt(im,2);
            maxim=max(img(:));
            minim=min(img(:));
            im0=uint8(255*(im-minim)/(maxim-minim));
        end

    end


end





