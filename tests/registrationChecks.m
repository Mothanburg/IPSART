function registrationChecks()
ref = randn(73,80)+1i*randn(73,80);
sec = circshift(ref,[2 -3])*exp(-0.6i);
points = ipsart.insar.controlPoints(ref,12,13);
[shift,q,scores] = ipsart.insar.coarseOffsets(ref,sec,points,7,5);
closeTo(shift,repmat([2 -3],size(points,1),1),0);
sub = ipsart.insar.fineOffsets(shift,scores);
closeTo(mean(sub,1),[2 -3],0.02);
sub(1,:) = [20 50];
keep = ipsart.insar.inliers(sub,q);
assert(~keep(1) && all(keep(2:end)));
model = ipsart.insar.fitOffsets(points(keep,:),shift(keep,:));
aligned = ipsart.insar.resample(sec,model,size(ref));
assert(isnan(aligned(end,1)));
gamma = ipsart.insar.coherence(ref,aligned,[5 5],0.6);
closeTo(gamma(9,9),1,1e-11);
z = ipsart.insar.interferogram(ref,aligned);
closeTo(angle(z(9,9)),0.6,1e-11);
closeTo(ipsart.insar.goldstein(z(5:60,5:60),0),z(5:60,5:60),0);
filtered = ipsart.insar.goldstein(z,0.5,16);
assert(all(isfinite(filtered(10:20,10))) && isnan(filtered(end,1)));
assert(isnan(ipsart.insar.coherence(0,0,[1 1])));
[r,c] = ndgrid(1:73,1:80);
smooth = conv2(rand(73,80),ones(5),'same');
sec = interp2(smooth,c+0.35,r-0.25,'linear',0);
[s,~,scores] = ipsart.insar.coarseOffsets(smooth,sec,points,7,5);
closeTo(mean(ipsart.insar.fineOffsets(s,scores),1),[0.25 -0.35],0.14);
end
