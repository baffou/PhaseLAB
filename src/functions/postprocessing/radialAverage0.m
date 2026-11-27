function [profile, w, cx, cy] = radialAverage0(IMG, center, Rmax, opt)
    arguments
        IMG
        center = []
        Rmax = []
        opt.centerMethod (1,:) {mustBeMember(opt.centerMethod,{'1pixel','9pixelAverage'})} = '1pixel'
    end
    % computes the radial average of the image IMG around the cx,cy point
    % w is the vector of radii starting from zero
    [Ny,Nx] = size(IMG);
    
    
    if isempty(center) && isempty(Rmax)
        hh = figure();
        imagesc(IMG);
        set(gca,'dataAspectRatio',[1 1 1])
        [cx, cy] = ginput(1);
        w = 1:floor(0.9*sqrt(Nx*Nx+Ny*Ny)/2);
        cx = round(cx);
        cy = round(cy);
        
        while isvalid(hh)
            pause(0.1)
        end
    elseif isempty(Rmax)
        cx = round(center(1));
        cy = round(center(2));
        w = 1:floor(0.9*sqrt(Nx*Nx+Ny*Ny)/2);
    else
        cx = round(center(1));
        cy = round(center(2));
        
        w = 0:Rmax;
    end
    
    
    [X, Y] = meshgrid( (1:Nx)-cx, (1:Ny)-cy);

    R = sqrt(X.^2 + Y.^2);
    Nw = length(w);
    profile = zeros(Nw,1);
    for ii = 1:Nw % radius of the circle
        mask = (w(ii)-1<R & R<w(ii)+1); % smooth 1 px around the radius  
        %values = (1-abs(R(mask)-i)) .* double(IMG(mask)); % smooth based on distance to ring, doesn't work!
        values = IMG(mask); % without smooth
        profile(ii) = mean( values(:) );
    end

    if strcmp(opt.centerMethod, '1pixel')
        profile1 = IMG(cy,cx);
    else
        profile1 = mean(mean(IMG(cy-1:cy+1,cx-1:cx+1)));
    end
    profile = [profile1;profile];
end



