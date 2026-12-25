function info = capabilities()
    % Probe actual MEX loading and precision support with tiny identity jobs.
    info.version = ipsart.version();
    info.platform = computer('arch');
    info.matlab = true;

    for name = {'cpu', 'vulkan'}
        module = ['ipsart_' name{1}];
        status.path = which(module);
        status.installed = exist(module, 'file') == 3;

        for precision = {'single', 'double'}
            kind = precision{1};
            probe = struct('available', false, 'device', '', 'driver', 0, ...
                           'physical', false, 'reason', 'Missing MEX');
            if status.installed
                try
                    [out, metrics, device] = feval(module, ones(1, kind), 0, 1, 1);
                    assert(isa(out, kind) && out == 1, 'Identity probe failed.');
                    probe.device = device;
                    probe.driver = metrics(4);
                    probe.physical = logical(metrics(5));
                    probe.available = true;
                    probe.reason = '';
                catch err
                    probe.reason = err.message;
                end
            end
            status.(kind) = probe;
        end
        info.(name{1}) = status;
    end

    info.vulkan.experimental = true;
end
