function report = gpuExperiment(sizes, repeats, requirePhysical)
    % Hardware acceptance by default. Pass false only for local software checks.
    if nargin < 1
        sizes = [256 1024 2048];
    end
    if nargin < 2
        repeats = 5;
    end
    if nargin < 3
        requirePhysical = true;
    end
    previous = rng(42);
    cleanup = onCleanup(@() rng(previous));
    report.capabilities = ipsart.capabilities();
    report.release = version;
    report.repeats = repeats;
    report.requirePhysical = requirePhysical;
    report.cases = {};
    report.valid = true;
    if ~isfolder('build')
        mkdir('build');
    end
    for precision = {'single', 'double'}
        t = precision{1};
        probe = report.capabilities.vulkan.(t);
        if ~probe.available && strcmp(t, 'double') && ...
                ~isempty(strfind(probe.reason, 'No Vulkan compute device supporting FP64'))
            fprintf('Skipping unsupported FP64.\n');
            continue
        end
        assert(probe.available, '%s', probe.reason);
        assert(~requirePhysical || probe.physical, ...
               'Expected physical GPU, selected %s.', probe.device);
        fprintf('%s, driver %u, %s\n', probe.device, probe.driver, t);
        for side = sizes
            for n = 2:4
                channels = cell(1, n);
                for j = 1:n
                    channels{j} = complex(randn(side, side, t), randn(side, side, t));
                end
                m = ipsart.polsar.fromChannels(['C' num2str(n)], channels{:});
                clear channels;
                entry = benchmarkIPSART(m, repeats, 512);
                report.cases{end + 1} = entry;
                report.valid = report.valid && entry.multilook.valid && entry.refinedLee.valid;
                save('build/gpu-report.mat', 'report');
                clear m;
            end
        end
    end
    assert(~isempty(report.cases) && report.valid, 'Numerical tolerance exceeded.');
end
