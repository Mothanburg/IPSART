function gpuExperiment()
% Run on a dedicated physical GPU host with software ICDs disabled.
rng(42);
[status,device] = system('vulkaninfo --summary');
assert(status==0 && ~isempty(regexp(device,'(DISCRETE|INTEGRATED)_GPU','once')),...
    'A physical Vulkan device and vulkaninfo are required.');
disp(device);
release = version;
for precision = {'single','double'}
    channel = @() complex(randn(1024,1024,precision{1}),randn(1024,1024,precision{1}));
    m = ipsart.polsar.fromChannels('C3',channel(),channel(),channel());
    try
        report.(precision{1}) = benchmarkIPSART(m);
    catch err
        if ~strcmp(precision{1},'double') || ~contains(err.message,'No Vulkan compute device supporting FP64')
            rethrow(err);
        end
        report.double = 'FP64 unavailable';
    end
end
save('build/gpu-report.mat','device','release','report');
end
