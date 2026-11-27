function exportImage(A, fileName, opt)
% function that exports and eps image, without axes, without anything, so
% that it can be directly used in an eps file, with a link. This way, when
% Maltab modifies again the eps image, it is automatically updated in the
% eps file, and in the LaTeX article file.
arguments
    A
    fileName
    opt.colormap = parula
    opt.clim = []
    opt.imresize = []
end

if ~isempty(opt.imresize)
    A = imresize(A, opt.imresize, 'nearest');
end

%[path, fileName0, ext] = fileparts(fileName); % file name without the extension
if min(size(A))<80
    fac = 100/min(size(A));
else
    fac = 1;
end
h = figure();
imagesc(A);
ha = gca;
ha.Visible = 'off';
ha.InnerPosition = [0 0 1 1];
h.MenuBar = "none";
colormap(opt.colormap)
drawnow
set(h,'Position',[560   428   fac*size(A,2)   fac*size(A,1)])
axis normal
set(gca,'YDir','normal')
if isempty(opt.clim)
    opt.clim = [min(A(:)),max(A(:))];
end
clim(opt.clim)
drawnow

exportgraphics(ha, fileName, 'BackgroundColor', 'none');

% Correct the EPS bounding box
str = fileread(fileName);

pattern = '%%BoundingBox:\s*(-?\d+)\s+(-?\d+)\s+(-?\d+)\s+(-?\d+)';
tokens = regexp(str, pattern, 'tokens', 'once');

if ~isempty(tokens)
    bb = str2double(tokens);

    % Remove the extra point on the right and top edges
    bb(3:4) = bb(3:4) - 1;

    replacement = sprintf('%%%%BoundingBox: %d %d %d %d', bb);

    str = regexprep(str, pattern, replacement, 'once');

    fid = fopen(fileName, 'w');
    fwrite(fid, str, 'char');
    fclose(fid);
end

close(h)