function out = goldstein(z, alpha, block, smooth)
    % Overlap-add spectral weighting with 50 percent overlap.
    % Optional smooth sets an odd boxcar kernel width for spectrum magnitude smoothing (default 1).
    if nargin < 3
        block = 32;
    end
    if nargin < 4
        smooth = 1;
    end
    validateattributes(alpha, {'numeric'}, {'real', 'scalar', '>=', 0, '<=', 1});
    validateattributes(block, {'numeric'}, {'positive', 'integer', 'scalar', 'even', 'finite'});
    validateattributes(smooth, {'numeric'}, {'positive', 'odd', 'integer', 'scalar', 'finite'});
    assert(ismatrix(z) && isfloat(z), 'Expected a floating point interferogram.');
    if alpha == 0
        out = z;
        return
    end

    valid = isfinite(z);
    z(~valid) = 0;
    [h, w] = size(z);
    out = zeros(h, w, class(z));
    weight = out;

    taper = cast(sin(pi * ((1:block) - 0.5) / block).^2, class(z));
    win = taper.' * taper;
    step = block / 2;
    kernel = ones(smooth, smooth, class(z)) / (smooth * smooth);

    for r = 1 - step:step:h
        for c = 1 - step:step:w
            rows = max(1, r):min(h, r + block - 1);
            cols = max(1, c):min(w, c + block - 1);
            blend = win(rows - r + 1, cols - c + 1);
            F = fft2(z(rows, cols), block, block);
            mag = abs(F);
            if smooth > 1
                mag = conv2(fftshift(mag), kernel, 'same');
                mag = ifftshift(mag);
            end
            peak = max(mag(:));
            if peak > 0
                F = F .* (mag / peak).^alpha;
            end
            y = ifft2(F);
            out(rows, cols) = out(rows, cols) + blend .* y(1:numel(rows), 1:numel(cols));
            weight(rows, cols) = weight(rows, cols) + blend;
        end
    end

    out = out ./ weight;
    out(~valid) = NaN;
end
