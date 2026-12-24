function regression()
% Deterministic MATLAB-language checks. Also runnable under Octave.
previous = rng(42);
cleanup = onCleanup(@() rng(previous));
matrixChecks();
powerChecks();
geometryChecks();
registrationChecks();
ioChecks();
sceneSmoke();
backendChecks();
fprintf('IPSART regression checks passed.\n');
end

function matrixChecks()
for n = 2:4
    args = cell(1,n);
    for k = 1:n
        args{k} = randn(1,7)+1i*randn(1,7);
    end
    c = ipsart.polsar.fromChannels(['C' num2str(n)],args{:});
    t = c.transform();
    back = t.transform();
    closeTo(c.array(),back.array(),2e-14);
    closeTo(c.span(),t.span(),2e-14);
    closeTo(c.component(n,1),conj(c.component(1,n)),0);
    assert(isequal(size(c.array()),[1 7 n n]));
    [H,~,A] = ipsart.polsar.cloudePottier(t);
    closeTo(H,zeros(1,7),1e-12);
    assert(all(isfinite(A)));
end
x = ipsart.polsar.fromChannels('T4',1,2i,3,4);
v = [5;-3;2i+3;1i*(2i-3)]/sqrt(2);
closeTo(reshape(x.array(),4,4),v*v',1e-14);
x = ipsart.polsar.fromChannels('T3',1,2i,3,4);
closeTo(reshape(x.array(),3,3),v(1:3)*v(1:3)',1e-14);
x = ipsart.polsar.fromChannels('T2',1,1i);
closeTo(x.component(1,2),1i,1e-14);
fails(@() ipsart.polsar.C2(reshape([1 1i;1i 1],1,1,2,2)));
fails(@() ipsart.polsar.cloudePottier(diagonal([1 0 -1])));
[H,alpha,A] = ipsart.polsar.cloudePottier(diagonal([1 1 0]));
closeTo([H alpha A],[log(2)/log(3) 45 1],1e-12);
[H,alpha,A] = ipsart.polsar.cloudePottier(diagonal([0 0 0]));
closeTo([H alpha A],[0 0 0],0);
end

function m = diagonal(d)
m = ipsart.polsar.T3(reshape(diag(d),1,1,3,3));
end

function powerChecks()
for f = {@ipsart.polsar.yamaguchi,@ipsart.polsar.g4u}
    [s,d,v,h] = f{1}(diagonal([1 0 0]));
    closeTo([s d v h],[1 0 0 0],1e-12);
    [s,d,v,h] = f{1}(diagonal([0 1 0]));
    closeTo([s d v h],[0 1 0 0],1e-12);
    [s,d,v,h] = f{1}(diagonal([2 1 1]));
    closeTo([s d v h],[0 0 4 0],1e-12);
    helix = ipsart.polsar.T3(reshape([0 0 0;0 1 1i;0 -1i 1],1,1,3,3));
    [s,d,v,h] = f{1}(helix);
    closeTo([s d v h],[0 0 0 2],1e-12);
end
[s,d,v] = ipsart.polsar.freemanDurden(diagonal([7 3 1]));
closeTo([s d v],[5 2 4],1e-12);
[s,d,v] = ipsart.polsar.freemanDurden(diagonal([0 0 0]));
closeTo([s d v],[0 0 0],0);
% A nonzero T13 distinguishes G4U from the rotated Yamaguchi model.
% VV/HH = 6/14 is below -2 dB, hence V=15/4 and z loses V/6.
t = [7 2 1i;2 3 0;-1i 0 1];
for sign = [-1 1]
    t(1,2) = sign*2;
    t(2,1) = sign*2;
    m = ipsart.polsar.T3(reshape(t,1,1,3,3));
    [s,d,v,h] = ipsart.polsar.yamaguchi(m);
    expected = 5.125+1.375^2/5.125;
    closeTo([s d v h],[expected 7.25-expected 3.75 0],1e-12);
    [s,d,v,h] = ipsart.polsar.g4u(m);
    expected = expected+1/5.125;
    closeTo([s d v h],[expected 7.25-expected 3.75 0],1e-12);
end
m = ipsart.polsar.fromChannels('C3',rand(30),1i*rand(30),randn(30));
m = ipsart.sar.multilook(m,[3 2]);
m = ipsart.polsar.refinedLee(m,6);
for f = {@ipsart.polsar.yamaguchi,@ipsart.polsar.g4u}
    [s,d,v,h] = f{1}(m);
    assert(all([s(:);d(:);v(:);h(:)]>=0));
    closeTo(s+d+v+h,m.span(),1e-12);
end
[s,d,v] = ipsart.polsar.freemanDurden(m);
closeTo(s+d+v,m.span(),1e-12);
rgb = ipsart.visualization.pauliRGB(m);
assert(max(rgb(:))==1);
m = ipsart.polsar.fromChannels('C2',[1 2;1 2],[1 4;1 4]);
tree = ipsart.experimental.PolBPT(m);
labels = tree.prune(2);
assert(numel(unique(labels))==2);
for method = {'wishart','g0'}
    y = ipsart.experimental.classify(m,labels,method{1});
    assert(numel(unique(y))==2);
end
end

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
end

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

function ioChecks()
for data = {uint16(reshape(1:12,2,3,2)),single(1i*rand(1,7,2)),rand(5)+1i*rand(5)}
    file = tempname;
    ipsart.io.writeEnvi(file,data{1});
    cleanup = onCleanup(@() deletePair(file));
    y = ipsart.io.readEnvi(file);
    assert(isequal(data{1},y) && strcmp(class(y),class(data{1})));
    clear cleanup
end
end

function deletePair(file)
delete(file);
delete([file '.hdr']);
end

function backendChecks()
names = {'matlab'};
for b = {'cpu','vulkan'}
    if exist(['ipsart_' b{1}],'file')==3
        names{end+1} = b{1};
        mexName = ['ipsart_' b{1}];
        fails(@() feval(mexName,ones(3),1,3,4));
        fails(@() feval(mexName,ones(3),0,0,2));
        fails(@() feval(mexName,1i*ones(3),0,1,1));
        fails(@() feval(mexName,sparse(eye(3)),0,1,1));
    end
end
disp(names);
for type = {'single','double'}
    x = cast(randn(29,31)+1i*randn(29,31),type{1});
    if isa(x,'double') && any(strcmp(names,'vulkan'))
        try
            ipsart.sar.multilook(x,[1 1],'vulkan');
        catch err
            if isempty(strfind(err.message,'No Vulkan compute device supporting FP64'))
                rethrow(err);
            end
            disp('Vulkan FP64 unavailable, precision rejection verified.');
            names(strcmp(names,'vulkan')) = [];
        end
    end
    tol = 300*eps(type{1});
    expected = ipsart.sar.multilook(x,[2 3],'matlab');
    closeTo(expected(1,1),sum(sum(x(1:2,1:3)))/6,tol);
    for b = names
        y = ipsart.sar.multilook(x,[2 3],b{1},7);
        closeTo(y,expected,tol);
        assert(strcmp(class(y),type{1}));
    end
    for n = 2:4
        channels = {x,conj(x),circshift(x,2),real(x)};
        m = ipsart.polsar.fromChannels(['C' num2str(n)],channels{1:n});
        ref = ipsart.polsar.refinedLee(m,4,'matlab');
        for b = names
            out = ipsart.polsar.refinedLee(m,4,b{1},11);
            closeTo(out.planes,ref.planes,tol);
            assert(strcmp(class(out.planes),type{1}));
        end
    end
end
for sign = [-1 1]
    x = repmat(2+sign*[-ones(1,7) ones(1,8)],13,1);
    m = ipsart.polsar.fromChannels('C2',single(x),single(1i*x));
    for b = names
        out = ipsart.polsar.refinedLee(m,4,b{1},5);
        closeTo(out.planes,m.planes,1e-6);
    end
end
x = ones(11);
x(6,6) = 20;
m = ipsart.polsar.fromChannels('C2',x,x);
out = ipsart.polsar.refinedLee(m,4);
v = out.span();
assert(v(6,6)>100 && v(6,6)<800);
fails(@() ipsart.sar.multilook(x,[1 0]));
fails(@() ipsart.sar.multilook(x,[2 3],'bad'));
assert(strcmp(ipsart.internal.profile('test',[3 2 1.4],[0 0 0],1e-6),'cpu'));
assert(strcmp(ipsart.internal.profile('test',[3 2 1],[0 0 1],1e-6),'cpu'));
assert(strcmp(ipsart.internal.profile('test',[3 2 1],[0 0 0],1e-6),'vulkan'));
end

function closeTo(x,y,tolerance)
assert(isequal(size(x),size(y)) && all(abs(x(:)-y(:))<=tolerance),...
    'Difference exceeds tolerance %g (max %g).',tolerance,max(abs(x(:)-y(:))));
end

function fails(f)
try
    value = f(); %#ok<NASGU>
catch
    return
end
error('Expected an exception.');
end
