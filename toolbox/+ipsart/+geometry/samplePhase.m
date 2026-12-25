function samples = samplePhase(ref, sec, times, ranges, seed, wavelength, axes, height)
    % Direct unwrapped reference phase samples on a time-by-range grid.
    if nargin < 7 || isempty(axes)
        axes = [6378137 6356752.314245179];
    end
    if nargin < 8
        height = 0;
    end
    validateattributes(times, {'double'}, {'real', 'finite', 'vector', 'nonempty'});
    validateattributes(ranges, {'double'}, {'real', 'finite', 'positive', 'vector', 'nonempty'});
    [samples.time, samples.range] = ndgrid(times, ranges);
    [phase, points, secTime] = ...
        ipsart.geometry.referencePhase(ref, sec, samples.time, samples.range, ...
                                       seed, wavelength, axes, height);
    samples.phase = phase;
    samples.points = points;
    samples.secondaryTime = secTime;
end
