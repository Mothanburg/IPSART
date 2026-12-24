function geometryChecks()
epoch = [230;101;145];
t = 174.125;
p = [7e6+0*epoch (epoch-t)*7500 0*epoch];
v = [0*epoch 7500+0*epoch 0*epoch];
ref = ipsart.geometry.Orbit(epoch,p,v);
sec = ipsart.geometry.Orbit(epoch,p+[123 750 0],v);
xyz = [6378137*cos(0.06) 0 6356752.314245179*sin(0.06)];
range = norm([7e6 0 0]-xyz);
seed = xyz+[450 -120 75];
closeTo(ipsart.geometry.groundPoint(ref,t,range,seed),xyz,2e-6);
[time,r] = ipsart.geometry.radarCoordinates(ref,xyz);
closeTo([time r],[t range],1e-8);
[phi,~,ts] = ipsart.geometry.referencePhase(ref,sec,t,range,seed,0.056);
closeTo(ts,t-0.1,1e-9);
expected = 4*pi*(norm([7000123 0 0]-xyz)-range)/0.056;
closeTo(phi,expected,2e-6);
closeTo(ipsart.insar.removePhase(exp(1i*expected),phi),1,2e-6);
[time,r] = ipsart.geometry.radarGrid(2,3,t,100,range,299792458);
closeTo([time r],[t+0.01 range+1],1e-9);
fails(@() ref.interpolate(99));
fails(@() ipsart.geometry.radarCoordinates(ref,[7e6 1e8 0]));
fails(@() ipsart.geometry.groundPoint(ref,t,5,seed));
arc = ipsart.geometry.Orbit([0;3],[0 0 0;27 9 3],[0 0 1;27 6 1]);
[p,v,a] = arc.interpolate(2);
closeTo([p v a],[8 4 2 12 4 1 12 2 0],1e-12);
samples = ipsart.geometry.samplePhase(ref,sec,t+linspace(-1,1,7), ...
    range+linspace(-4000,4000,8),seed,0.056);
[model,training] = ipsart.geometry.fitPhase(samples);
check = ipsart.geometry.samplePhase(ref,sec,t+[-0.73 -0.24 0.65], ...
    range+[-3230 -910 1730 3200],seed,0.056);
[~,held] = ipsart.geometry.evaluatePhase(model,check.time,check.range,check.phase);
fprintf('Phase fit maximum error %.4g rad, held out %.4g rad.\n',training.maxAbs,held.maxAbs);
assert(training.maxAbs<0.01 && held.maxAbs<0.01);
check.phase(:) = 0;
fails(@() ipsart.geometry.fitPhase(check));
end
