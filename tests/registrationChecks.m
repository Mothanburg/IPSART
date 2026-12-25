function registrationChecks()
    ref = randn(73, 80) + 1i * randn(73, 80);
    sec = circshift(ref, [2 -3]) * exp(-0.6i);
    points = ipsart.insar.controlPoints(ref, 12, 13);
    [shift, q, scores] = ipsart.insar.coarseOffsets(ref, sec, points, 7, 5);
    closeTo(shift, repmat([2 -3], size(points, 1), 1), 0);
    % Rectangular [row col] radius and search support.
    [shiftRect, ~] = ipsart.insar.coarseOffsets(ref, sec, points, [7 5], [4 5]);
    closeTo(shiftRect, repmat([2 -3], size(points, 1), 1), 0);
    sub = ipsart.insar.fineOffsets(shift, scores);
    closeTo(mean(sub, 1), [2 -3], 0.02);
    sub(1, :) = [20 50];
    keep = ipsart.insar.inliers(sub, q);
    assert(~keep(1) && all(keep(2:end)));
    model = ipsart.insar.fitOffsets(points(keep, :), shift(keep, :));
    aligned = ipsart.insar.resample(sec, model, size(ref));
    assert(isnan(aligned(end, 1)));
    % Direct displacement field input and single-precision preservation.
    field = zeros(size(ref, 1), size(ref, 2), 2);
    field(:, :, 1) = 2;
    field(:, :, 2) = -3;
    alignedField = ipsart.insar.resample(single(sec), field, size(ref), 'linear');
    phaseErr = abs(angle(ref(15, 15) * conj(alignedField(15, 15))) - 0.6);
    assert(isa(alignedField, 'single') && phaseErr < 1e-5);

    % Pre-stacking with stackCreating onto common integer overlap.
    s1 = circshift(ref, [3 -2]);
    s2 = circshift(ref, [-1 4]);
    [rCrop, s1Crop, s2Crop] = ipsart.insar.stackCreating(ref, [20 25], s1, [23 23], s2, [19 29]);
    assert(isequal(size(rCrop.image), size(s1Crop.image)) && ...
           isequal(size(rCrop.image), size(s2Crop.image)));
    assert(rCrop.rowSkip == 1 && rCrop.colSkip == 2 && s1Crop.rowSkip == 4 && s2Crop.colSkip == 6);
    closeTo(rCrop.image(5:20, 5:20), s1Crop.image(5:20, 5:20), 0);
    closeTo(rCrop.image(5:20, 5:20), s2Crop.image(5:20, 5:20), 0);
    fails(@() ipsart.insar.stackCreating(ones(5, 5), [1 1], ones(5, 5), [20 20]));

    gamma = ipsart.insar.coherence(ref, aligned, [5 5], 0.6);
    closeTo(gamma(9, 9), 1, 1e-11);
    z = ipsart.insar.interferogram(ref, aligned);
    closeTo(angle(z(9, 9)), 0.6, 1e-11);
    fails(@() ipsart.insar.interferogram(uint16(ones(4)), uint16(ones(4))));
    fails(@() ipsart.insar.removePhase(uint16(ones(4)), 0));
    closeTo(ipsart.insar.goldstein(z(5:60, 5:60), 0), z(5:60, 5:60), 0);
    filtered = ipsart.insar.goldstein(z, 0.5, 16);
    assert(all(isfinite(filtered(10:20, 10))) && isnan(filtered(end, 1)));
    smoothed = ipsart.insar.goldstein(z, 0.5, 16, 3);
    assert(all(isfinite(smoothed(10:20, 10))) && isnan(smoothed(end, 1)));
    assert(isnan(ipsart.insar.coherence(0, 0, [1 1])));
    [r, c] = ndgrid(1:73, 1:80);
    smooth = conv2(rand(73, 80), ones(5), 'same');
    sec = interp2(smooth, c + 0.35, r - 0.25, 'linear', 0);
    [s, ~, scores] = ipsart.insar.coarseOffsets(smooth, sec, points, 7, 5);
    closeTo(mean(ipsart.insar.fineOffsets(s, scores), 1), [0.25 -0.35], 0.14);
end
