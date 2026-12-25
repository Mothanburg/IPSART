function [out, stats] = compute(op, x, args, backend, tile)
    validateattributes(tile, {'numeric'}, {'scalar', 'positive', 'integer', 'finite'});
    tile = double(tile);
    [h, w, p] = size(x);
    pixels = h * w;
    if pixels <= 65536
        bucket = 'small';
    elseif pixels <= 1048576
        bucket = 'medium';
    else
        bucket = 'large';
    end
    key = sprintf('%s-%s-%d-%s-%d', op, class(x), p, bucket, tile);
    backend = char(backend);
    if strcmp(backend, 'auto')
        backend = ipsart.internal.profile(key);
    end
    assert(any(strcmp(backend, {'cpu', 'matlab', 'vulkan'})), 'Unsupported backend.');
    native = ['ipsart_' backend];
    if ~strcmp(backend, 'matlab') && exist(native, 'file') ~= 3
        error('ipsart:Backend', 'Missing %s MEX.', native);
    end
    lee = strcmp(op, 'lee');
    stride = [1 1];
    if ~lee
        stride = args;
    end
    sz = floor([h w] ./ stride);
    assert(all(sz > 0), 'Look window exceeds image.');
    out = zeros([sz p], class(x));
    stats = struct('backend', backend, 'key', key, 'transferSeconds', 0, ...
                   'deviceBytes', 0, 'transferBytes', 0, 'tileBytes', 0, ...
                   'device', '', 'driver', 0, 'physical', false);
    step = max(1, floor(tile ./ stride));
    for c = 1:step(2):sz(2)
        for r = 1:step(1):sz(1)
            first = [r c];
            last = min(sz, first + step - 1);
            lo = max(1, (first - 1) .* stride + 1 - 3 * lee);
            hi = min([h w], last .* stride + 3 * lee);
            block = x(lo(1):hi(1), lo(2):hi(2), :);
            if strcmp(backend, 'matlab')
                if lee
                    y = ipsart.internal.lee(block, args(1), args(2));
                else
                    count = last - first + 1;
                    a = reshape(block, args(1), count(1), args(2), count(2), p);
                    y = reshape(mean(mean(a, 1), 3), [count p]);
                end
            else
                [y, info, device] = feval(native, block, double(lee), args(1), args(2));
                stats.device = device;
                stats.driver = info(4);
                stats.physical = logical(info(5));
                stats.transferSeconds = stats.transferSeconds + info(1);
                stats.deviceBytes = max(stats.deviceBytes, info(2));
                stats.transferBytes = stats.transferBytes + info(3);
            end
            bytesPerElem = 4 + 4 * isa(x, 'double');
            stats.tileBytes = max(stats.tileBytes, (numel(y) + numel(block)) * bytesPerElem);
            offset = lee * (first - lo);
            yr = (1:last(1) - r + 1) + offset(1);
            yc = (1:last(2) - c + 1) + offset(2);
            out(r:last(1), c:last(2), :) = y(yr, yc, :);
        end
    end
end
