function report = benchmarkIPSART(m,repeats,tile)
% Warm each full path and calibrate auto for this session and configuration.
if nargin<2, repeats = 5; end
if nargin<3, tile = 512; end
validateattributes(repeats,{'numeric'},{'integer','positive','scalar','finite'});
names = {'matlab','cpu','vulkan'};
ops = {'multilook','refinedLee'};
calls = {@(b) ipsart.sar.multilook(m,[2 2],b,tile),...
         @(b) ipsart.polsar.refinedLee(m,4,b,tile)};
tolerance = 1e-10;
if isa(m.planes,'single'), tolerance = 5e-5; end
for k = 1:2
    invoke = calls{k};
    times = inf(1,3);
    errors = times;
    for j = 1:3
        b = names{j};
        [y,stats] = invoke(b);
        if j==1, reference = y.planes; end
        elapsed = zeros(1,repeats);
        transfer = elapsed;
        for run = 1:repeats
            t = tic;
            [y,stats] = invoke(b);
            elapsed(run) = toc(t);
            transfer(run) = stats.transferSeconds;
        end
        assert(strcmp(class(reference),class(y.planes)),'Precision changed.');
        delta = max(abs(y.planes(:)-reference(:)));
        errors(j) = double(delta)/max(realmin,double(max(abs(reference(:)))));
        times(j) = median(elapsed);
        bytes = 4+4*isa(reference,'double');
        record = struct('device',stats.device,'driver',stats.driver,'physical',stats.physical,...
            'precision',class(reference),'shape',size(m.planes),'seconds',times(j),'relativeMaxError',errors(j),...
            'maxError',double(delta),'transferSeconds',median(transfer),...
            'transferBytes',stats.transferBytes,'deviceBytes',stats.deviceBytes,...
            'tileBytes',stats.tileBytes,'arrayBytes',bytes*(numel(m.planes)+numel(y.planes)));
        report.(ops{k}).(b) = record;
        fprintf('%s %s %.6g s, relative max error %.3g\n',ops{k},b,times(j),errors(j));
    end
    eligible = times;
    if ~stats.physical, eligible(3) = inf; end
    choice = ipsart.internal.profile(stats.key,eligible,errors,tolerance);
    report.(ops{k}).valid = all(isfinite(errors) & errors<=tolerance);
    report.(ops{k}).tolerance = tolerance;
    report.(ops{k}).auto = choice;
    report.(ops{k}).speedup = min(times(1:2))/times(3);
    fprintf('auto = %s, Vulkan speedup %.3gx\n',choice,report.(ops{k}).speedup);
end
end
