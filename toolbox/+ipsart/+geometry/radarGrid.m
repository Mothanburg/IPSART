function [time, range] = radarGrid(row, col, startTime, prf, nearRange, samplingRate)
    % One-based lines/samples, Hz, metres. Range spacing is c/(2*samplingRate).
    validateattributes(prf, {'double'}, {'scalar', 'finite', 'real', 'positive'});
    validateattributes(samplingRate, {'double'}, {'scalar', 'finite', 'real', 'positive'});
    time = startTime + (row - 1) / prf;
    range = nearRange + (col - 1) * (299792458 / (2 * samplingRate));
end
