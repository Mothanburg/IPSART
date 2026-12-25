function [counts, xCenters, yCenters] = hist2d(x, y, varargin)
    % Two-dimensional density histogram with optional heatmap display.
    validateattributes(x, {'numeric'}, {'real', 'nonempty'});
    validateattributes(y, {'numeric'}, {'real', 'size', size(x)});
    x = double(x(:));
    y = double(y(:));
    valid = isfinite(x) & isfinite(y);
    x = x(valid);
    y = y(valid);
    assert(~isempty(x), 'Expected at least one finite (x,y) pair.');

    opts.xLim = [min(x) max(x)];
    opts.yLim = [min(y) max(y)];
    opts.xNumBins = 200;
    opts.yNumBins = 200;
    opts.cmap = '';
    opts.background = [1 1 1];
    opts.plot = (nargout == 0);

    assert(mod(numel(varargin), 2) == 0, 'Expected name-value pairs.');
    for k = 1:2:numel(varargin)
        name = char(varargin{k});
        assert(isfield(opts, name), 'Unknown option: %s', name);
        opts.(name) = varargin{k + 1};
    end
    validateattributes(opts.xLim, {'numeric'}, {'real', 'finite', 'numel', 2});
    validateattributes(opts.yLim, {'numeric'}, {'real', 'finite', 'numel', 2});
    assert(opts.xLim(2) > opts.xLim(1) && opts.yLim(2) > opts.yLim(1), ...
           'Histogram limits must have upper > lower.');
    validateattributes(opts.xNumBins, {'numeric'}, {'scalar', 'integer', 'positive', 'finite'});
    validateattributes(opts.yNumBins, {'numeric'}, {'scalar', 'integer', 'positive', 'finite'});
    validateattributes(opts.background, {'numeric'}, ...
                       {'real', 'finite', 'numel', 3, '>=', 0, '<=', 1});

    nx = double(opts.xNumBins);
    ny = double(opts.yNumBins);
    xEdges = linspace(opts.xLim(1), opts.xLim(2), nx + 1);
    yEdges = linspace(opts.yLim(1), opts.yLim(2), ny + 1);
    xCenters = (xEdges(1:end - 1) + xEdges(2:end)) / 2;
    yCenters = (yEdges(1:end - 1) + yEdges(2:end)) / 2;

    inBox = x >= opts.xLim(1) & x <= opts.xLim(2) & y >= opts.yLim(1) & y <= opts.yLim(2);
    x = x(inBox);
    y = y(inBox);
    if isempty(x)
        counts = zeros(ny, nx);
    else
        xi = min(nx, max(1, floor((x - opts.xLim(1)) / (opts.xLim(2) - opts.xLim(1)) * nx) + 1));
        yi = min(ny, max(1, floor((y - opts.yLim(1)) / (opts.yLim(2) - opts.yLim(1)) * ny) + 1));
        counts = accumarray([yi xi], 1, [ny nx]);
    end

    if opts.plot
        imagesc(xCenters, yCenters, counts);
        axis xy;
        cmapName = char(opts.cmap);
        if isempty(cmapName)
            if exist('parula', 'file') || exist('parula', 'builtin')
                cmapName = 'parula';
            else
                cmapName = 'viridis';
            end
        end
        cm = feval(cmapName, 256);
        cm(1, :) = opts.background(:).';
        colormap(gca, cm);
    end
end
