function report = benchmarkIPSART(m, repeats, tile)
    % Warm each available backend and calibrate auto for this session.
    if nargin < 2
        repeats = 5;
    end
    if nargin < 3
        tile = 512;
    end
    validateattributes(repeats, {'numeric'}, {'integer', 'positive', 'scalar', 'finite'});
    info = ipsart.capabilities();
    cls = class(m.planes);
    names = {'matlab', 'cpu', 'vulkan'};
    available = [true, info.cpu.(cls).available, info.vulkan.(cls).available];
    ops = {'multilook', 'refinedLee'};
    calls = {@(b) ipsart.sar.multilook(m, [2 2], b, tile), ...
             @(b) ipsart.polsar.refinedLee(m, 4, b, tile)};
    tolerance = 1e-10;
    if strcmp(cls, 'single')
        tolerance = 5e-5;
    end
    for k = 1:2
        invoke = calls{k};
        times = inf(1, 3);
        errors = inf(1, 3);
        vulkanPhysical = false;
        key = '';
        for j = 1:3
            if ~available(j)
                continue
            end
            b = names{j};
            [y, stats] = invoke(b);
            key = stats.key;
            if j == 1
                reference = y.planes;
            end
            elapsed = zeros(1, repeats);
            transfer = elapsed;
            for run = 1:repeats
                t = tic;
                [y, stats] = invoke(b);
                elapsed(run) = toc(t);
                transfer(run) = stats.transferSeconds;
            end
            assert(strcmp(class(reference), class(y.planes)), 'Precision changed.');
            delta = max(abs(y.planes(:) - reference(:)));
            errors(j) = double(delta) / max(realmin, double(max(abs(reference(:)))));
            times(j) = median(elapsed);
            if j == 3
                vulkanPhysical = stats.physical;
            end
            bytes = 4 + 4 * isa(reference, 'double');
            arrayBytes = bytes * (numel(m.planes) + numel(y.planes));
            record = struct('device', stats.device, 'driver', stats.driver, ...
                            'physical', stats.physical, 'precision', class(reference), ...
                            'shape', size(m.planes), 'seconds', times(j), ...
                            'relativeMaxError', errors(j), 'maxError', double(delta), ...
                            'transferSeconds', median(transfer), ...
                            'transferBytes', stats.transferBytes, ...
                            'deviceBytes', stats.deviceBytes, ...
                            'tileBytes', stats.tileBytes, 'arrayBytes', arrayBytes);
            report.(ops{k}).(b) = record;
            fprintf('%s %s %.6g s, relative max error %.3g\n', ops{k}, b, times(j), errors(j));
        end
        eligible = times;
        if ~vulkanPhysical
            eligible(3) = inf;
        end
        choice = ipsart.internal.profile(key, eligible, errors, tolerance);
        tested = available;
        report.(ops{k}).valid = all(isfinite(errors(tested)) & errors(tested) <= tolerance);
        report.(ops{k}).tolerance = tolerance;
        report.(ops{k}).auto = choice;
        if available(2)
            report.(ops{k}).cpuSpeedup = times(1) / times(2);
        else
            report.(ops{k}).cpuSpeedup = NaN;
        end
        if available(3)
            report.(ops{k}).speedup = min(times(1:2)) / times(3);
            fprintf('auto = %s, CPU speedup %.3gx, Vulkan speedup %.3gx\n', ...
                    choice, report.(ops{k}).cpuSpeedup, report.(ops{k}).speedup);
        else
            report.(ops{k}).speedup = NaN;
            fprintf('auto = %s, CPU speedup %.3gx\n', choice, report.(ops{k}).cpuSpeedup);
        end
    end
end
