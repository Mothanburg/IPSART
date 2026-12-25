function result = publicScenes()
    % Run from repository root after preparing the checksummed public fixtures.
    x = readBlock('rio.bin', 2, 96, 96, 4);
    slc = reshape(complex(x(1, :, :, :), x(2, :, :, :)), 96, 96, 4);
    reference = readBlock('rio-reference.bin', 1, 24, 24, 2);
    C = ipsart.polsar.fromChannels('C3', slc(:, :, 1), slc(:, :, 2), slc(:, :, 3), slc(:, :, 4));
    C = ipsart.sar.multilook(C, [4 4], 'matlab');
    H = ipsart.polsar.cloudePottier(C);
    [s, d, v, h] = ipsart.polsar.g4u(C);
    span = C.span();
    refSpan = reshape(reference(:, :, :, 1), [], 1);
    result.meanEntropy = mean(H(:));
    result.relativeSpanError = max(abs(refSpan - span(:))) / max(span(:));
    result.entropyError = max(abs(reshape(reference(:, :, :, 2), [], 1) - H(:)));
    result.relativePowerError = max(abs(s(:) + d(:) + v(:) + h(:) - span(:))) / max(span(:));

    assert(max([result.relativeSpanError result.entropyError result.relativePowerError]) < 1e-10);
    data = reshape(readBlock('etna.bin', 1, 20, 20, 4), 20, 20, 4);
    phase = (4 * pi / 56) * data(:, :, 1:3);
    acMinusAB = ipsart.insar.interferogram(exp(1i * phase(:, :, 2)), exp(1i * phase(:, :, 1)));
    z = ipsart.insar.removePhase(acMinusAB, phase(:, :, 3));
    reference = data(:, :, 4);
    result.closureRMSE = sqrt(mean(angle(z(:)).^2));
    result.closureError = max(abs(angle(z(:) .* exp(-1i * reference(:)))));
    assert(result.closureError < 1e-12);
    disp(result);
end

function x = readBlock(file, channels, h, w, n)
    fid = fopen(fullfile('build', file), 'rb', 'ieee-le');
    assert(fid >= 0, 'Run experiments/prepare.py first.');
    cleanup = onCleanup(@() fclose(fid));
    x = permute(reshape(fread(fid, Inf, 'double'), channels, w, h, n), [1 3 2 4]);
end
