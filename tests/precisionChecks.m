function precisionChecks()
    % Known, band-limited, periodic complex texture. Use independent interior chips.
    previous = rng(42);
    cleanup = onCleanup(@() rng(previous));
    n = 128;
    [f, g] = ndgrid(ifftshift(-n / 2:n / 2 - 1) / n);
    spectrum = fft2(randn(n) + 1i * randn(n)) .* (abs(f) < 0.37 & abs(g) < 0.37);
    ref = ifft2(spectrum);
    points = ipsart.insar.controlPoints(ref, 30, 33);
    errors = [];
    for d = [2.31 -3.43; -1.48 0.27; 0.13 1.85].'
        sec = ifft2(spectrum .* exp(-2i * pi * (f * d(1) + g * d(2)))) * exp(0.8i);
        coarse = ipsart.insar.coarseOffsets(ref, sec, points, 24, 6);
        [shift, peak] = ipsart.insar.dftOffsets(ref, sec, points, coarse, 24);
        assert(all(peak > 0.96));
        errors = [errors; shift - d.']; %#ok<AGROW>
    end
    rmse = sqrt(mean(sum(errors.^2, 2)));
    fprintf('DFT displacement RMSE %.5g pixels.\n', rmse);
    assert(rmse < 0.05);
    bad = ipsart.insar.dftOffsets(ones(20), ones(20), [8 8], [0 0], 4);
    assert(all(isnan(bad)));
    [r, c] = ndgrid(1:60, 1:65);
    d = [0.32 -0.45];
    model = ipsart.insar.fitOffsets([1 1], d, 0);
    for kind = {'single', 'double'}
        sec = cast(1.3 * exp(2i * pi * (0.17 * r - 0.23 * c)), kind{1});
        aligned = ipsart.insar.resample(sec, model, size(sec), 'sinc');
        expected = 1.3 * exp(2i * pi * (0.17 * (r + d(1)) - 0.23 * (c + d(2))));
        ratio = aligned(9:end - 8, 9:end - 8) ./ expected(9:end - 8, 9:end - 8);
        amplitude = max(abs(abs(ratio(:)) - 1));
        phase = max(abs(angle(ratio(:))));
        fprintf('Sinc %s relative amplitude %.4g, phase %.4g rad.\n', kind{1}, amplitude, phase);
        assert(amplitude < 0.002 && phase < 0.002 && isa(aligned, kind{1}));
        assert(all(isnan(aligned(end, :))) && all(isnan(aligned(:, 1))));
    end
end
