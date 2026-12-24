function samples = samplePhase(ref,sec,times,ranges,seed,wavelength,axes)
% Direct unwrapped reference phase samples on a time-by-range grid.
if nargin<7, axes = [6378137 6356752.314245179]; end
validateattributes(times,{'double'},{'real','finite','vector','nonempty'});
validateattributes(ranges,{'double'},{'real','finite','positive','vector','nonempty'});
[samples.time,samples.range] = ndgrid(times,ranges);
[samples.phase,samples.points,samples.secondaryTime] = ipsart.geometry.referencePhase( ...
    ref,sec,samples.time,samples.range,seed,wavelength,axes);
end
