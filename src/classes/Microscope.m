%% PhaseLAB package
% Class that defines the microscope setup and layered medium)
%
% Microscope(OB)
%  OB: Objective object
%  ->To be used for numerical simulations
%
% Microscope(OB,f_TL)
%  f_TL: focal length of the tube length
%  -> to be used when importing experimental images.
%  Can also be used for numerical simulations.
%
% Microscope(OB,f_TL,camera,software)
%  -> camera ID and software only required when importing and
%  processing interferograms
%
% OB can be an object vector.

% author: Guillaume Baffou
% affiliation: CNRS, Institut Fresnel
% date: Aug 24, 2020

classdef Microscope  <  handle & matlab.mixin.Copyable
    
    properties %(NonCopyable)
        Objective Objective % Objective object
        CGcam  CGcamera     % CGcamera object
    end
    properties
        f_TL       = 180 % Actual focal length of the tube lens used in the microscope not necessarily the one advised by the constructor.
        software  char   % software used with the microscope. Should be within the private property list obj.softwareList
    end
    
    properties (Dependent)
        M (1,1) {mustBeNumeric} % Microscope magnification, take into accound Mobj, f_TL, relaylensZoom 
        Mobj     % Objective magnification
        NA       % numerical aperture of the objective lens
        objBrand % Brand of the objective lens
        pxSize   % pixel size at the focal plane (usually in the 60 nm range)
        Lx       % Field of view width
        Ly       % field of view height
    end
    
    properties
        zo (1,1) {mustBeNumeric} = 0  % Position in z of the imaged plane. Only useful for numerical simulation, not for processing exp data.
        T0                            % Microscope temperature
        refl (1,1) logical = false    % boolean. 1 if used in reflection. used for temperature imaging
    end

    % Hidden
    properties (Access = private, Constant)
        softwareList = {'Sid4Bio','PHAST','CG','PhaseLIVE','polarCGMcontrol','PhaseLAB','other'}
        f_Nikon      = 200;  % focal length of the TL recommended by Nikon
        f_Thorlabs   = 200;  % focal length of the TL recommended by Thorlabs
        f_Leica      = 200;  % focal length of the TL recommended by Leica
        f_Olympus    = 180;  % focal length of the TL recommended by Olympus
        f_Zeiss      = 165;  % focal length of the TL recommended by Zeiss
    end
     
    properties(Access = {?Methods}) % private
        f_brand % tubelens recommended by the manufacturer. Used to compute the actual mgnification, which can be different from the one specified by the manufacturer if another tube lens focal length is used.        
    end
    
    
    methods

        function m = Microscope(OB,f_TL,CGcam,software)
            %Microscope(M)
            %Microscope(OB)
            %Microscope(OB, brand)
            %Microscope(OB, f_TL)
            %Microscope(OB, f_TL, CGcam)
            %Microscope(OB, f_TL, Cam)
            %Microscope(OB, f_TL, CGcam, 'software')
            arguments
                OB = Objective()
                f_TL = 180
                CGcam = CGcamera()
                software {mustBeMember(software,{'Sid4Bio','PHAST','PhaseLIVE','PhaseLAB','polarCGMcontrol','other'})} = 'other'
            end

            if isnumeric(OB) % OB is the magnification
                m.Objective = Objective(OB);
            elseif isa(OB,'Objective')
                m.Objective = OB;
            else
                error('First input must be an Objective object')
            end
            
            m.CGcam = CGcam;
            m.software = software;
            
            m.Objective = OB;
            if nargin~=1
                m.f_TL = f_TL;
            end                        

            m.f_brand=m(1).(['f_' m.Objective.brand]);

        end      

        function val = pxSizePhasics(obj)
            % returns the pixel size of the phase image in [m]. When using a Phasics (binning) software.
            p_p = obj.CGcam.dxSize;
            zeta = obj.CGcam.zeta;
            val = abs(p_p*zeta/obj.M);
        end
        
        function sigma = sigmaTheo(MI)
            % returns the theoretical noise standard deviation expected on the OPD image with this particular microscope.
            Z = abs(MI.CGcam.zoom);
            Gamma = MI.CGcam.CG.Gamma;
            d = MI.CGcam.distance();
            w = MI.CGcam.Camera.fullWellCapacity;
            Nim = 1;
            Npx = MI.CGcam.Camera.Nx;
            p = MI.CGcam.Camera.dxSize;
            sigma = p*Gamma/(Z*d) * sqrt(2/(Nim*w)) * sqrt(log10(Npx*Npx))/(8*sqrt(2));
        end
        
        %set/get methods
        function val = get.Mobj(m)      % Magnification of the objective, specified by the manufacturer.
            val = m.Objective.Mobj;
        end

        function val = get.NA(m)      % Magnification of the objective, specified by the manufacturer.
            val = m.Objective.NA;
        end

        function val = get.objBrand(m)      % Magnification of the objective, specified by the manufacturer.
            val = m.Objective.brand;
        end

        function set.f_TL(m,val)
            if isnumeric(val)
               m.f_TL = val;
            elseif strcmpi(val,'nikon')
                m.f_TL = m.f_Nikon;
            elseif strcmpi(val,'zeiss')
                m.f_TL = m.f_Zeiss;
            elseif strcmpi(val,'leica')
                m.f_TL = m.f_Leica;
            elseif strcmpi(val,'olympus')
                m.f_TL = m.f_Olympus;
            elseif strcmpi(val,'Thorlabs')
                m.f_TL = m.f_Thorlabs;
            elseif all(isstrprop(val, 'digit')) % such as text: '165' or "165"
                m.f_TL = str2double(val);
            else
                error('wrong microscope brand')
            end

            if m.f_TL<3 % focal length specified in [m]
                m.f_TL = m.f_TL*1000;
            end

        end
           
        function set.zo(obj,z)
            if abs(z)>0.1
                warning('Are you sure z0 is in nanometer?')
            end
            obj.zo = z;
        end

        function set.software(m,str)
            if isa(str,'char')
                if ismember(str,m.softwareList)
                    m.software = str;
                else
                    fprintf(['Error: ' '''' str ''': Unkown software name.\n'])
                    fprintf('Here is the list of software names:\n\n')

                    for ii = 1:numel(m.softwareList)
                        disp(['''' m.softwareList{ii} ''''])
                    end
                    error(' ')
                end
            else
                error('the property software must be a string')
            end                    
        end

        function set.CGcam(m,str)
            if isa(str,'char')
                Lia = ismember(str,m.CGcamList);
                if max(Lia)
                    m.CGcam = CGcamera(str);
                else
                    fprintf(['Error: ' '''' str ''': Unkown camera name.\n'])
                    fprintf('Here is the list of camera names:\n\n')

                    for ii = 1:numel(m.CGcamList)
                        disp(['''' m.CGcamList{ii} ''''])
                    end
                    fprintf('\n')

                    error(' ')
                end
            elseif isa(str,'CGcamera')
                m.CGcam = str;
            elseif isa(str,'Camera')
                m.CGcam = CGcamera(str);
            else
                error('not a proper input type')
            end                    
            
        end
        
        function set.Objective(obj,val)
            if isa(val,'Objective')
                obj.Objective = val;
            end
        end
        
        function val = get.pxSize(obj)
            % pixel size at the focal plane
            val = abs( obj.CGcam.dxSize()/obj.M );
        end

        function val = get.M(obj)
            %val = -m.Mobj*m.CGcam.zoom*m.f_TL/m.f_brand;
            val = -obj.Mobj*obj.f_TL/obj.f_brand; % I remove the zoom from this expression to match the camera-shrink description
        end

        function val = get.Lx(obj)
            val = obj.pxSize*obj.CGcam.Camera.Nx; % I remove the zoom from this expression to match the camera-shrink description
        end

        function val = get.Ly(obj)
            val = obj.pxSize*obj.CGcam.Camera.Ny; % I remove the zoom from this expression to match the camera-shrink description
        end

    end


    methods(Static,Hidden)

        function val = MIpath()
            val = fileparts(which('Microscope.m'));
        end

        function val = CGcamList()
            % returns the list of available cameras
            CGcameraList = dir([Microscope.MIpath '/../spec/CGcameras/*.txt']);
            Nc = numel(CGcameraList);
            val = cell(Nc,1);
            for ic = 1:Nc
                val{ic} = CGcameraList(ic).name(1:end-4);
            end
        end    
        
        function val = CamList()
            % returns the list of available cameras
            cameraList = dir([Microscope.MIpath '/../spec/Cameras/*.json']);
            Nc = numel(cameraList);
            val = cell(Nc,1);
            for ic = 1:Nc
                val{ic} = cameraList(ic).name(1:end-4);
            end
        end    
        
        function val = CGlist()
            % returns the list of available cameras
            gratingList = dir([Microscope.MIpath '/../spec/CG/*.json']);
            Nc = numel(gratingList);
            val = cell(Nc,1);
            for ic = 1:Nc
                val{ic} = gratingList(ic).name(1:end-4);
            end
        end    

    end

end