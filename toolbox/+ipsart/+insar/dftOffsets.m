function [shift, peak] = dftOffsets(ref, sec, points, coarse, radius, upsample)
    % Refine integer offsets on tapered complex chips around the coarse match.
    if nargin < 6
        upsample = 50;
    end
    ipsart.internal.image(ref);
    ipsart.internal.image(sec);
    validateattributes(radius, {'numeric'}, {'integer', 'finite', 'scalar', '>=', 2});
    validateattributes(upsample, {'numeric'}, {'integer', 'finite', 'scalar', 'positive'});
    validateattributes(points, {'numeric'}, {'integer', 'positive', 'finite', 'ncols', 2});
    validateattributes(coarse, {'numeric'}, {'real', 'size', size(points)});
    radius = double(radius);
    upsample = double(upsample);
    points = double(points);
    coarse = double(coarse);

    n = 2 * radius + 1;
    idx = -radius:radius;
    win = 0.5 + 0.5 * cos(pi * idx / radius);
    taper = win.' * win;
    lags = (-upsample:upsample) / upsample;
    % Evaluate only the +/-1 pixel neighborhood of the inverse cross spectrum.
    kernel = exp((2i * pi / n) * lags.' * ifftshift(idx));

    shift = nan(size(points));
    peak = nan(size(points, 1), 1);

    for k = 1:size(points, 1)
        p = points(k, :);
        q = p + coarse(k, :);
        if any(~isfinite(q))
            continue
        end
        assert(all(q == fix(q)), 'Expected integer coarse offsets.');
        if any(min(p, q) <= radius) || any(p + radius > size(ref)) || any(q + radius > size(sec))
            continue
        end
        a = double(ref(p(1) + idx, p(2) + idx));
        b = double(sec(q(1) + idx, q(2) + idx));
        a = (a - mean(a(:))) .* taper;
        b = (b - mean(b(:))) .* taper;
        normAB = norm(a, 'fro') * norm(b, 'fro');
        if normAB == 0
            continue
        end
        score = abs(kernel * (fft2(b) .* conj(fft2(a))) * kernel.') / (n * n * normAB);
        [peak(k), i] = max(score(:));
        [r, c] = ind2sub(size(score), i);
        shift(k, :) = coarse(k, :) + lags([r c]);
    end
end
