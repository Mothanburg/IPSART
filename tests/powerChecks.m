function powerChecks()
    for f = {@ipsart.polsar.yamaguchi, @ipsart.polsar.g4u}
        [s, d, v, h] = f{1}(diagonal([1 0 0]));
        closeTo([s d v h], [1 0 0 0], 1e-12);
        [s, d, v, h] = f{1}(diagonal([0 1 0]));
        closeTo([s d v h], [0 1 0 0], 1e-12);
        [s, d, v, h] = f{1}(diagonal([2 1 1]));
        closeTo([s d v h], [0 0 4 0], 1e-12);
        helix = ipsart.polsar.T3(reshape([0 0 0; 0 1 1i; 0 -1i 1], 1, 1, 3, 3));
        [s, d, v, h] = f{1}(helix);
        closeTo([s d v h], [0 0 0 2], 1e-12);
    end
    [s, d, v] = ipsart.polsar.freemanDurden(diagonal([7 3 1]));
    closeTo([s d v], [5 2 4], 1e-12);
    [s, d, v] = ipsart.polsar.freemanDurden(diagonal([0 0 0]));
    closeTo([s d v], [0 0 0], 0);
    % A nonzero T13 distinguishes G4U from the rotated Yamaguchi model.
    % VV/HH = 6/14 is below -2 dB, hence V=15/4 and z loses V/6.
    t = [7 2 1i; 2 3 0; -1i 0 1];
    for sign = [-1 1]
        t(1, 2) = sign * 2;
        t(2, 1) = sign * 2;
        m = ipsart.polsar.T3(reshape(t, 1, 1, 3, 3));
        [s, d, v, h] = ipsart.polsar.yamaguchi(m);
        expected = 5.125 + 1.375^2 / 5.125;
        closeTo([s d v h], [expected 7.25 - expected 3.75 0], 1e-12);
        [s, d, v, h] = ipsart.polsar.g4u(m);
        expected = expected + 1 / 5.125;
        closeTo([s d v h], [expected 7.25 - expected 3.75 0], 1e-12);
    end
    m = ipsart.polsar.fromChannels('C3', rand(30), 1i * rand(30), randn(30));
    m = ipsart.sar.multilook(m, [3 2]);
    m = ipsart.polsar.refinedLee(m, 6);
    for f = {@ipsart.polsar.yamaguchi, @ipsart.polsar.g4u}
        [s, d, v, h] = f{1}(m);
        assert(all([s(:); d(:); v(:); h(:)] >= 0));
        closeTo(s + d + v + h, m.span(), 1e-12);
    end
    [s, d, v] = ipsart.polsar.freemanDurden(m);
    closeTo(s + d + v, m.span(), 1e-12);
    rgb = ipsart.visualization.pauliRGB(m);
    assert(max(rgb(:)) == 1);
    m = ipsart.polsar.fromChannels('C2', [1 2; 1 2], [1 4; 1 4]);
    tree = ipsart.experimental.PolBPT(m);
    labels = tree.prune(2);
    assert(numel(unique(labels)) == 2);
    for method = {'wishart', 'g0'}
        y = ipsart.experimental.classify(m, labels, method{1});
        assert(numel(unique(y)) == 2);
    end
end
