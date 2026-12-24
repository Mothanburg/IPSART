function [model,residual] = fitPhase(samples)
% Total degree five polynomial in normalized time and range.
coords = [samples.time(:) samples.range(:)];
model.center = (max(coords)+min(coords))/2;
model.scale = (max(coords)-min(coords))/2;
assert(all(model.scale>0),'Time and range must both vary.');
A = ipsart.internal.phaseDesign(model,samples.time,samples.range);
validateattributes(samples.phase,{'double'},{'real','finite','size',size(samples.time)});
assert(rank(A)==21,'Insufficient independent samples for degree five.');
model.coefficients = A\samples.phase(:);
[~,residual] = ipsart.geometry.evaluatePhase(model,samples.time,samples.range,samples.phase);
end
