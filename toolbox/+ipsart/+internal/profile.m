function backend = profile(key, times, errors, tolerance)
    % Session-local backend decisions. Times/errors are ordered MATLAB, CPU, Vulkan.
    % Defaults to CPU when ipsart_cpu MEX is installed, otherwise MATLAB.
    persistent keys choices
    if isempty(keys)
        keys = {};
        choices = {};
    end
    idx = find(strcmp(key, keys), 1);
    if nargin > 1
        if isempty(idx)
            idx = numel(keys) + 1;
        end
        times(~isfinite(errors) | errors > tolerance | times <= 0 | ~isfinite(times)) = inf;
        [best, pick] = min(times(1:2));
        assert(isfinite(best), 'No valid CPU baseline.');
        if numel(times) >= 3 && times(3) <= best / 1.5
            pick = 3;
        end
        names = {'matlab', 'cpu', 'vulkan'};
        keys{idx} = key;
        choices{idx} = names{pick};
    end
    if ~isempty(idx)
        backend = choices{idx};
    elseif exist('ipsart_cpu', 'file') == 3
        backend = 'cpu';
    else
        backend = 'matlab';
    end
end
