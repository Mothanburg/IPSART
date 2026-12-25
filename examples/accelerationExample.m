function result = accelerationExample()
    % Compare available paths. The example works with a portable installation.
    previous = rng(42);
    cleanup = onCleanup(@() rng(previous));
    result.info = ipsart.capabilities();
    x = complex(randn(128, 128, 'single'), randn(128, 128, 'single'));
    for name = {'matlab', 'cpu', 'vulkan'}
        b = name{1};
        if ~strcmp(b, 'matlab') && ~result.info.(b).single.available
            continue
        end
        timer = tic;
        [y, stats] = ipsart.sar.multilook(x, [2 2], b, 64);
        stats.seconds = toc(timer);
        if strcmp(b, 'matlab')
            ref = y;
        end
        stats.error = max(abs(y(:) - ref(:)));
        result.(b) = stats;
        fprintf('%s %s %.4g s, maximum error %.4g\n', b, stats.device, stats.seconds, stats.error);
    end
end
