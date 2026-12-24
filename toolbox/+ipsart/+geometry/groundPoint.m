function xyz = groundPoint(orbit,t,range,seed,axes)
% Intersect zero Doppler, slant range in metres and a reference ellipsoid.
% Seed selects the look side. This is a single-pixel solve.
if nargin<5, axes = [6378137 6356752.314245179]; end
validateattributes(axes,{'double'},{'size',[1 2],'real','finite','positive'});
validateattributes(seed,{'double'},{'size',[1 3],'real','finite'});
validateattributes(range,{'double'},{'scalar','finite','real','positive'});
assert(isscalar(t),'Expected one azimuth epoch.');
[p,v] = orbit.interpolate(t);
assert(norm(v)>0,'Stationary sensor.');
v = v/norm(v);
radius = axes([1 1 2]);
xyz = seed;
for iter = 1:30
    d = xyz-p;
    normal = xyz./radius.^2;
    % Row scaling puts all residuals in metres.
    f = [dot(v,d); norm(d)-range; (dot(xyz,normal)-1)*axes(1)/2];
    J = [v; d/norm(d); normal*axes(1)];
    if ~all(isfinite(J(:))) || rcond(J)<1e-12, break; end
    if norm(f,inf)<1e-8, return; end
    xyz = xyz-(J\f).';
end
error('ipsart:Location','Singular or nonconvergent range-Doppler intersection.');
end
