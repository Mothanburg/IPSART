function result = insarExample()
    % A constant phase and known integer shift on coherent synthetic chips.
    previous = rng(42);
    cleanup = onCleanup(@() rng(previous));
    ref = randn(128) + 1i * randn(128);
    sec = circshift(ref, [2 -3]) * exp(-0.6i);
    points = ipsart.insar.controlPoints(ref, 24, 24);
    [coarse, q] = ipsart.insar.coarseOffsets(ref, sec, points, 16, 6);
    result.shifts = ipsart.insar.dftOffsets(ref, sec, points, coarse, 16);
    ok = ipsart.insar.inliers(result.shifts, q);
    model = ipsart.insar.fitOffsets(points(ok, :), result.shifts(ok, :), 1);
    aligned = ipsart.insar.resample(sec, model, size(ref), 'sinc');
    z = ipsart.insar.interferogram(ref, aligned);
    result.filtered = ipsart.insar.goldstein(ipsart.insar.removePhase(z, 0.6), 0.5);
    result.gamma = ipsart.insar.coherence(ref, aligned, [7 7], 0.6);
    fprintf('Median coherence %.6f\n', median(abs(result.gamma(isfinite(result.gamma)))));
end
