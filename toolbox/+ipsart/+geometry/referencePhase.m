function [phase,points,secondaryTime] = referencePhase(ref,sec,time,range,seed,wavelength,axes)
% Reference times conjugate secondary. Supply matching arrays on the ref grid.
if nargin<7, axes = [6378137 6356752.314245179]; end
validateattributes(wavelength,{'double'},{'real','finite','positive','scalar'});
assert(isequal(size(time),size(range)),'Provide matching time/range grids.');
phase = zeros(size(time));
secondaryTime = phase;
points = zeros(numel(time),3);
for k = 1:numel(time)
    points(k,:) = ipsart.geometry.groundPoint(ref,time(k),range(k),seed,axes);
    [secondaryTime(k),r] = ipsart.geometry.radarCoordinates(sec,points(k,:));
    phase(k) = 4*pi*(r-range(k))/wavelength;
end
end
