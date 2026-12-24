function result = geometryExample()
% ECEF trajectories with an along-track and radial baseline.
t = [100;165;230];
p = [7e6+0*t 7500*(t-165) 0*t];
v = [0*t 7500+0*t 0*t];
ref = ipsart.geometry.Orbit(t,p,v);
sec = ipsart.geometry.Orbit(t,p+[123 750 0],v);
seed = [6378137*cos(0.06) 0 6356752.314245179*sin(0.06)];
r = norm(seed-p(2,:));
samples = ipsart.geometry.samplePhase(ref,sec,164:0.25:166,r+(-3000:1000:3000),seed,0.056);
[result.model,result.training] = ipsart.geometry.fitPhase(samples);
check = ipsart.geometry.samplePhase(ref,sec,[164.1 165.1],r+[-500 500],seed,0.056);
[result.phase,result.validation] = ipsart.geometry.evaluatePhase( ...
    result.model,check.time,check.range,check.phase);
fprintf('Held-out maximum error %.4g rad\n',result.validation.maxAbs);
end
