function [phase, points, secondaryTime] = ...
    referencePhase(ref, sec, time, range, seed, wavelength, axes, height)
    % Reference times conjugate secondary. Supply matching arrays on the ref grid.
    if nargin < 7 || isempty(axes)
        axes = [6378137 6356752.314245179];
    end
    if nargin < 8
        height = 0;
    end
    validateattributes(wavelength, {'double'}, {'real', 'finite', 'positive', 'scalar'});
    assert(isequal(size(time), size(range)), 'Provide matching time/range grids.');
    if isscalar(height)
        validateattributes(height, {'double'}, {'real', 'finite', 'scalar'});
        hGrid = repmat(height, size(time));
    else
        validateattributes(height, {'double'}, {'real', 'finite', 'size', size(time)});
        hGrid = height;
    end
    phase = zeros(size(time));
    secondaryTime = phase;
    points = zeros(numel(time), 3);
    currentSeed = seed;
    for k = 1:numel(time)
        pt = ipsart.geometry.groundPoint(ref, time(k), range(k), currentSeed, axes, hGrid(k));
        points(k, :) = pt;
        currentSeed = pt;
        [secondaryTime(k), r] = ipsart.geometry.radarCoordinates(sec, pt);
        phase(k) = 4 * pi * (r - range(k)) / wavelength;
    end
end
