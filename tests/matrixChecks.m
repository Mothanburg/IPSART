function matrixChecks()
    for n = 2:4
        for cls = {'single', 'double'}
            tcls = cls{1};
            args = cell(1, n);
            for k = 1:n
                args{k} = cast(randn(2, 7) + 1i * randn(2, 7), tcls);
            end
            c = ipsart.polsar.fromChannels(['C' num2str(n)], args{:});
            assert(isequal(c.imageSize(), [2 7]) && numel(c.channels) == n);
            t = c.transform();
            back = t.transform();
            tol = 32 * eps(tcls);
            closeTo(c.array(), back.array(), tol * 20);
            closeTo(c.span(), t.span(), tol * 20);
            closeTo(c.component(n, 1), conj(c.component(1, n)), 0);
            assert(isequal(size(c.array()), [2 7 n n]) && isa(t.planes, tcls));
            sub = c.crop(1:2, 2:5);
            assert(isequal(sub.imageSize(), [2 4]));
            if strcmp(tcls, 'double')
                assert(isa(c.castPrecision('single').planes, 'single'));
                [H, ~, A] = ipsart.polsar.cloudePottier(t);
                closeTo(H, zeros(2, 7), 1e-12);
                assert(all(isfinite(A(:))));
            end
        end
    end
    x = ipsart.polsar.fromChannels('T4', 1, 2i, 3, 4);
    v = [5; -3; 2i + 3; 1i * (2i - 3)] / sqrt(2);
    closeTo(reshape(x.array(), 4, 4), v * v', 1e-14);
    x = ipsart.polsar.fromChannels('T3', 1, 2i, 3, 4);
    closeTo(reshape(x.array(), 3, 3), v(1:3) * v(1:3)', 1e-14);
    x = ipsart.polsar.fromChannels('T2', 1, 1i);
    closeTo(x.component(1, 2), 1i, 1e-14);
    fails(@() ipsart.polsar.C2(reshape([1 1i; 1i 1], 1, 1, 2, 2)));
    fails(@() ipsart.polsar.cloudePottier(diagonal([1 0 -1])));
    [H, alpha, A] = ipsart.polsar.cloudePottier(diagonal([1 1 0]));
    closeTo([H alpha A], [log(2) / log(3) 45 1], 1e-12);
    [H, alpha, A] = ipsart.polsar.cloudePottier(diagonal([0 0 0]));
    closeTo([H alpha A], [0 0 0], 0);
    % Sentinel-1 style co/cross dual-pol C2 stays in C2 basis for Cloude-Pottier.
    dual = ipsart.polsar.fromChannels('C2', ones(5), 1i * ones(5), {'VV', 'VH'});
    look = ipsart.sar.multilook(dual, [2 2]);
    filtered = ipsart.polsar.refinedLee(look, 4.5);
    assert(isequal(filtered.channels, {'VV', 'VH'}));
    fails(@() dual.transform());
    cCo = ipsart.polsar.fromChannels('C2', 1, 0, {'VV', 'VH'});
    [Hd, ad, Ad] = ipsart.polsar.cloudePottier(cCo);
    closeTo([Hd ad Ad], [0 0 1], 1e-12);

    cCross = ipsart.polsar.fromChannels('C2', 0, 1, {'VV', 'VH'});
    [Hd, ad, Ad] = ipsart.polsar.cloudePottier(cCross);
    closeTo([Hd ad Ad], [0 90 1], 1e-12);

    cEye = ipsart.polsar.C2(reshape(eye(2), 1, 1, 2, 2), {'VV', 'VH'});
    [Hd, ad, Ad] = ipsart.polsar.cloudePottier(cEye);
    closeTo([Hd ad Ad], [1 45 0], 1e-12);
    fails(@() ipsart.polsar.fromChannels('T2', 1, 2, {'HH', 'HV'}));
    fails(@() ipsart.polsar.fromChannels('C2', 1, 2, {'HH', 'HH'}));
end
