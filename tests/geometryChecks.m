function geometryChecks()
    epoch = [230; 101; 145];
    t = 174.125;
    p = [7e6 + 0 * epoch (epoch - t) * 7500 0 * epoch];
    v = [0 * epoch 7500 + 0 * epoch 0 * epoch];
    ref = ipsart.geometry.Orbit(epoch, p, v);
    sec = ipsart.geometry.Orbit(epoch, p + [123 750 0], v);
    xyz = [6378137 * cos(0.06) 0 6356752.314245179 * sin(0.06)];
    range = norm([7e6 0 0] - xyz);
    seed = xyz + [450 -120 75];
    closeTo(ipsart.geometry.groundPoint(ref, t, range, seed), xyz, 2e-6);
    [time, r] = ipsart.geometry.radarCoordinates(ref, xyz);
    closeTo([time r], [t range], 1e-8);
    [phi, ~, ts] = ipsart.geometry.referencePhase(ref, sec, t, range, seed, 0.056);
    closeTo(ts, t - 0.1, 1e-9);
    expected = 4 * pi * (norm([7000123 0 0] - xyz) - range) / 0.056;
    closeTo(phi, expected, 2e-6);
    closeTo(ipsart.insar.removePhase(exp(1i * expected), phi), 1, 2e-6);

    % Exact geodetic height recovery at non-zero elevation (3500 m, mid-latitude).
    axes = [6378137 6356752.314245179];
    e2 = 1 - (axes(2) / axes(1))^2;
    lat = 0.06;
    hTarget = 3500;
    N = axes(1) / sqrt(1 - e2 * sin(lat)^2);
    xyzH = [(N + hTarget) * cos(lat) 0 (N * (1 - e2) + hTarget) * sin(lat)];
    rH = norm([7e6 0 0] - xyzH);
    closeTo(ipsart.geometry.groundPoint(ref, t, rH, seed, axes, hTarget), xyzH, 2e-6);

    % Baseline decomposition and differential topographic sensitivity check.
    base = ipsart.geometry.baseline(ref, sec, t, xyz, axes);
    closeTo(base.parallel^2 + base.perpendicular^2 + base.alongTrack^2, base.length^2, 1e-10);
    assert(base.incidence > 0 && base.incidence < 90 && base.lookAngle > 0 && base.lookAngle < 90);
    dh = 1.0;
    phi0 = ipsart.geometry.referencePhase(ref, sec, t, range, seed, 0.056, axes, 0);
    phi1 = ipsart.geometry.referencePhase(ref, sec, t, range, seed, 0.056, axes, dh);
    dPhiDh = (phi1 - phi0) / dh;
    expectedSlope = -4 * pi * base.perpendicular / (0.056 * base.rangeRef * sind(base.incidence));
    assert(abs(dPhiDh - expectedSlope) / abs(expectedSlope) < 2e-3);

    % High-order local Lagrange vs cubic Hermite on a 60 s circular Keplerian arc.
    Rorb = 7.078e6;
    omega = 7500 / Rorb;
    tOrb = (0:60:540)';
    pOrb = [Rorb * cos(omega * tOrb), Rorb * sin(omega * tOrb), zeros(size(tOrb))];
    vOrb = [-Rorb * omega * sin(omega * tOrb), Rorb * omega * cos(omega * tOrb), zeros(size(tOrb))];
    lagOrbit = ipsart.geometry.Orbit(tOrb, pOrb, vOrb, 'lagrange');
    herOrbit = ipsart.geometry.Orbit(tOrb, pOrb, vOrb, 'hermite');
    tq = 270.0;
    pTrue = [Rorb * cos(omega * tq), Rorb * sin(omega * tq), 0];
    vTrue = [-Rorb * omega * sin(omega * tq), Rorb * omega * cos(omega * tq), 0];
    [pLag, vLag] = lagOrbit.interpolate(tq);
    pHer = herOrbit.interpolate(tq);
    assert(norm(pLag - pTrue) < 1e-4 && norm(vLag - vTrue) < 1e-5);
    assert(norm(pLag - pTrue) < 1e-3 * norm(pHer - pTrue));

    [time, r] = ipsart.geometry.radarGrid(2, 3, t, 100, range, 299792458);
    closeTo([time r], [t + 0.01 range + 1], 1e-9);
    fails(@() ref.interpolate(99));
    fails(@() ipsart.geometry.radarCoordinates(ref, [7e6 1e8 0]));
    fails(@() ipsart.geometry.groundPoint(ref, t, 5, seed));
    arc = ipsart.geometry.Orbit([0; 3], [0 0 0; 27 9 3], [0 0 1; 27 6 1]);
    [p, v, a] = arc.interpolate(2);
    closeTo([p v a], [8 4 2 12 4 1 12 2 0], 1e-12);
    samples = ipsart.geometry.samplePhase(ref, sec, t + linspace(-1, 1, 7), ...
                                          range + linspace(-4000, 4000, 8), seed, 0.056);
    [model, training] = ipsart.geometry.fitPhase(samples);
    check = ipsart.geometry.samplePhase(ref, sec, t + [-0.73 -0.24 0.65], ...
                                        range + [-3230 -910 1730 3200], seed, 0.056);
    [~, held] = ipsart.geometry.evaluatePhase(model, check.time, check.range, check.phase);
    fprintf('Phase fit maximum error %.4g rad, held out %.4g rad.\n', training.maxAbs, held.maxAbs);
    assert(training.maxAbs < 0.01 && held.maxAbs < 0.01);
    % Also verify variable polynomial degree (e.g. degree 3).
    [model3, train3] = ipsart.geometry.fitPhase(samples, 3);
    assert(model3.degree == 3 && numel(model3.coefficients) == 10 && train3.maxAbs < 0.05);
    check.phase(:) = 0;
    fails(@() ipsart.geometry.fitPhase(check));
end
