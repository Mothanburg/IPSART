function result = realScene(file)
    % Trusted user MAT fixture. All ROI pixels use reference SLC coordinates.
    s = load(file);
    m = ipsart.polsar.fromChannels('C3', s.hh, s.hv, s.vv);
    m = ipsart.sar.multilook(m, [3 3]);
    m = ipsart.polsar.refinedLee(m, 9);
    [result.H, result.alpha, result.A] = ipsart.polsar.cloudePottier(m);
    [result.surface, result.dbl, result.volume, result.helix] = ipsart.polsar.g4u(m);
    assert(all(isfinite(result.H(:))) && all(result.H(:) <= 1 + 1e-5));
    residual = result.surface + result.dbl + result.volume + result.helix - m.span();
    assert(max(abs(residual(:))) <= 1e-5 * max(max(m.span())));
    points = ipsart.insar.controlPoints(s.ref, 24, 18);
    [coarse, q] = ipsart.insar.coarseOffsets(s.ref, s.sec, points, 10, 8);
    fine = ipsart.insar.dftOffsets(s.ref, s.sec, points, coarse, 10);
    keep = ipsart.insar.inliers(fine, q);
    result.points = points;
    result.offsets = fine;
    result.quality = q;
    result.keep = keep;
    result.model = ipsart.insar.fitOffsets(points(keep, :), fine(keep, :));
    aligned = ipsart.insar.resample(s.sec, result.model, size(s.ref), 'sinc');
    [r, c] = ndgrid(s.rows, s.cols);
    [t, d] = ipsart.geometry.radarGrid(r, c, s.t0, s.prf, s.nearRange, s.fs);
    refOrbit = ipsart.geometry.Orbit(s.t1, s.p1, s.v1);
    secOrbit = ipsart.geometry.Orbit(s.t2, s.p2, s.v2);
    result.phase = ipsart.geometry.referencePhase(refOrbit, secOrbit, t, d, s.seed, s.lambda);
    a = s.ref(s.rows, s.cols);
    b = aligned(s.rows, s.cols);
    z = ipsart.insar.interferogram(a, b);
    result.flat = ipsart.insar.removePhase(z, result.phase);
    result.filtered = ipsart.insar.goldstein(result.flat, 0.5);
    result.gamma = ipsart.insar.coherence(a, b, [7 7], result.phase);
    valid = abs(result.gamma(isfinite(result.gamma)));
    assert(~isempty(valid) && max(valid) <= 1 + 1e-5);
    result.matches = nnz(keep);
    fprintf('%d inliers, median coherence %.4f\n', result.matches, median(valid));
end
