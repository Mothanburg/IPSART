function utilityChecks()
    % Verify lookNumber, labelPooling, histStretch, hist2d, pauliRGB and dualPolModelBased.

    % lookNumber: near-square looks and minimum ground grid size.
    [az, rg, res] = ipsart.sar.lookNumber(3.5, 2.3, 30);
    assert(az == 1 && rg == 1 && abs(res(1) - 3.5) < 1e-12 && abs(res(2) - 4.6) < 1e-12);
    [az, rg, res] = ipsart.sar.lookNumber(3.5, 2.3, 30, 15);
    assert(res(1) >= 15 && res(2) >= 15 && az == 5 && rg == 4);
    [az, rg] = ipsart.sar.lookNumber(2.0, 10.0, 30);
    assert(az == 10 && rg == 1);
    fails(@() ipsart.sar.lookNumber(3, 2, 0));
    fails(@() ipsart.sar.lookNumber(3, 2, 90));
    fails(@() ipsart.sar.lookNumber(-1, 2, 30));

    % labelPooling: 2D and 1D row shape preservation.
    img = [1 2 10; 3 4 20];
    lbl = [1 1 2; 1 1 2];
    pooled = ipsart.sar.labelPooling(img, lbl, @mean);
    closeTo(pooled, [2.5 2.5 15; 2.5 2.5 15], 1e-12);
    rowPooled = ipsart.sar.labelPooling([2 4 9], [1 1 2], @max);
    assert(isequal(size(rowPooled), [1 3]) && isequal(rowPooled, [4 4 9]));
    fails(@() ipsart.sar.labelPooling(img, [0 1 2; 1 1 2]));
    fails(@() ipsart.sar.labelPooling(img, [1 1]));

    % histStretch: Base MATLAB only (no Statistics Toolbox), preserves precision.
    x = single(reshape(1:100, 10, 10));
    lin = ipsart.visualization.histStretch(x, 'linear');
    assert(isa(lin, 'single') && min(lin(:)) == 0 && max(lin(:)) == 1);
    pct = ipsart.visualization.histStretch(x, 'percentile', 10, 90);
    assert(isa(pct, 'single') && min(pct(:)) == 0 && max(pct(:)) == 1);
    assert(pct(1) == 0 && pct(end) == 1);
    opt = ipsart.visualization.histStretch(cat(3, x, 2 * x), 'optimized linear');
    assert(isequal(size(opt), [10 10 2]) && all(opt(:) >= 0 & opt(:) <= 1));
    lg = ipsart.visualization.histStretch([-5 0 1 100], 'log');
    assert(isreal(lg) && all(isfinite(lg(:))) && min(lg(:)) == 0 && max(lg(:)) == 1);
    flat = ipsart.visualization.histStretch(ones(4), 'linear');
    assert(all(flat(:) == 0));
    fails(@() ipsart.visualization.histStretch(x, 'percentile', 90, 10));

    % hist2d: filters out-of-range samples without crashing accumarray.
    xs = [-10 0 0.5 1 20];
    ys = [0 0.1 0.5 0.9 5];
    [counts, xc, yc] = ...
        ipsart.visualization.hist2d(xs, ys, 'xLim', [0 1], 'yLim', [0 1], ...
                                    'xNumBins', 4, 'yNumBins', 5);
    assert(isequal(size(counts), [5 4]) && sum(counts(:)) == 3 && numel(xc) == 4 && numel(yc) == 5);
    fails(@() ipsart.visualization.hist2d([1 2], [1 2], 'xLim', [2 1]));

    % pauliRGB: max, percentile, log and C4/T4 support.
    slc = @() randn(16) + 1i * randn(16);
    c4 = ipsart.polsar.fromChannels('C4', slc(), slc(), slc(), slc());
    for mode = {'max', 'percentile', 'log'}
        rgb = ipsart.visualization.pauliRGB(c4, mode{1});
        assert(isequal(size(rgb), [16 16 3]) && all(isfinite(rgb(:))) && ...
               min(rgb(:)) >= 0 && max(rgb(:)) <= 1 + 1e-12);
    end

    % dualPolModelBased: analytic pure targets and channel-order invariance.
    % Pure co-pol -> mv=0, ms=1, alpha=0 deg.
    cPureCo = ipsart.polsar.fromChannels('C2', 1, 0, {'VV', 'VH'});
    [ms, mv, alpha, ~] = ipsart.experimental.dualPolModelBased(cPureCo, 'V');
    closeTo([ms mv alpha], [1 0 0], 1e-12);
    % Pure cross-pol -> mv=0, ms=1, alpha=90 deg.
    cPureCr = ipsart.polsar.fromChannels('C2', 0, 1, {'VV', 'VH'});
    [ms, mv, alpha, ~] = ipsart.experimental.dualPolModelBased(cPureCr, 'V');
    closeTo([ms mv alpha], [1 0 90], 1e-12);
    % Pure random volume (3:1 co:cross) -> mv=4, ms=0.
    cVol = ipsart.polsar.C2(reshape(diag([3 1]), 1, 1, 2, 2), {'VV', 'VH'});
    [ms, mv, ~, ~] = ipsart.experimental.dualPolModelBased(cVol, 'V');
    closeTo([ms mv], [0 4], 1e-12);
    % Order invariance: {'VV','VH'} vs {'VH','VV'} for 'V', and {'HH','HV'} vs {'HV','HH'} for 'H'.
    a = 2 + 1i;
    b = 0.7 - 0.5i;
    cVVVH = ipsart.polsar.fromChannels('C2', a, b, {'VV', 'VH'});
    cVHVV = ipsart.polsar.fromChannels('C2', b, a, {'VH', 'VV'});
    [ms1, mv1, al1, de1] = ipsart.experimental.dualPolModelBased(cVVVH, 'V');
    [ms2, mv2, al2, de2] = ipsart.experimental.dualPolModelBased(cVHVV, 'V');
    closeTo([ms1 mv1 al1 de1], [ms2 mv2 al2 de2], 1e-12);
    cHHHV = ipsart.polsar.fromChannels('C2', a, b, {'HH', 'HV'});
    cHVHH = ipsart.polsar.fromChannels('C2', b, a, {'HV', 'HH'});
    [ms1, mv1, al1, de1] = ipsart.experimental.dualPolModelBased(cHHHV, 'H');
    [ms2, mv2, al2, de2] = ipsart.experimental.dualPolModelBased(cHVHH, 'H');
    closeTo([ms1 mv1 al1 de1], [ms2 mv2 al2 de2], 1e-12);
    cHHVV = ipsart.polsar.fromChannels('C2', 1, 1, {'HH', 'VV'});
    fails(@() ipsart.experimental.dualPolModelBased(cHHVV, 'V'));
    fails(@() ipsart.experimental.dualPolModelBased(cHHHV, 'V'));
end
