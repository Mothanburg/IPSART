function [shift, quality, scores] = coarseOffsets(ref, sec, points, radius, search)
    % Normalized amplitude correlation. Positive shift samples later in secondary.
    % radius and search accept either a scalar or [row col] pair.
    ipsart.internal.image(ref);
    ipsart.internal.image(sec);
    validateattributes(points, {'numeric'}, {'ncols', 2, 'integer', 'finite', 'positive'});
    validateattributes(radius, {'numeric'}, {'vector', 'integer', 'positive', 'finite'});
    validateattributes(search, {'numeric'}, {'vector', 'integer', 'positive', 'finite'});
    assert(numel(radius) == 1 || numel(radius) == 2, 'Expected scalar or [row col] radius.');
    assert(numel(search) == 1 || numel(search) == 2, 'Expected scalar or [row col] search.');
    rad = double(radius(:).');
    if isscalar(rad)
        rad = [rad rad];
    end
    srch = double(search(:).');
    if isscalar(srch)
        srch = [srch srch];
    end
    n = size(points, 1);
    shift = nan(n, 2);
    quality = nan(n, 1);
    scores = nan(2 * srch(1) + 1, 2 * srch(2) + 1, n);
    box = ones(2 * rad(1) + 1, 2 * rad(2) + 1);
    ar = -rad(1):rad(1);
    ac = -rad(2):rad(2);
    br = -rad(1) - srch(1):rad(1) + srch(1);
    bc = -rad(2) - srch(2):rad(2) + srch(2);
    for k = 1:n
        r = points(k, 1);
        c = points(k, 2);
        outSec = r + br(1) < 1 || c + bc(1) < 1 || ...
                 r + br(end) > size(sec, 1) || c + bc(end) > size(sec, 2);
        outRef = r + ar(1) < 1 || c + ac(1) < 1 || ...
                 r + ar(end) > size(ref, 1) || c + ac(end) > size(ref, 2);
        if outSec || outRef
            continue
        end
        target = double(abs(ref(r + ar, c + ac)));
        target = target - mean(target(:));
        region = double(abs(sec(r + br, c + bc)));
        region = region - mean(region(:));
        energy = conv2(region.^2, box, 'valid') - conv2(region, box, 'valid').^2 / numel(box);
        den = norm(target, 'fro') * sqrt(max(0, energy));
        score = conv2(region, rot90(target, 2), 'valid') ./ den;
        score(den == 0) = -inf;
        [peak, idx] = max(score(:));
        if ~isfinite(peak)
            continue
        end
        [i, j] = ind2sub(size(score), idx);
        shift(k, :) = [i - srch(1) - 1, j - srch(2) - 1];
        quality(k) = peak;
        scores(:, :, k) = score;
    end
end
