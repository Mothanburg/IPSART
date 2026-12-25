function [azimuthLooks, rangeLooks, resolution] = ...
    lookNumber(azimuthSpacing, rangeSpacing, incidenceAngle, gridSize)
    % Estimate integer multilook factors for near-square ground pixels.
    if nargin < 4
        gridSize = 0;
    end
    validateattributes(azimuthSpacing, {'numeric'}, {'real', 'scalar', 'finite', 'positive'});
    validateattributes(rangeSpacing, {'numeric'}, {'real', 'scalar', 'finite', 'positive'});
    validateattributes(incidenceAngle, {'numeric'}, {'real', 'scalar', 'finite', '>', 0, '<', 90});
    validateattributes(gridSize, {'numeric'}, {'real', 'scalar', 'finite', 'nonnegative'});
    az = double(azimuthSpacing);
    rg = double(rangeSpacing) / sind(double(incidenceAngle));
    if az > rg
        azimuthLooks = 1;
        rangeLooks = max(1, round(az / rg));
    else
        rangeLooks = 1;
        azimuthLooks = max(1, round(rg / az));
    end
    if gridSize > 0
        azimuthLooks = max(azimuthLooks, ceil(double(gridSize) / az));
        rangeLooks = max(rangeLooks, ceil(double(gridSize) / rg));
    end
    resolution = [az * azimuthLooks, rg * rangeLooks];
end
