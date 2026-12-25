function backendChecks()
    names = {'matlab'};
    for b = {'cpu', 'vulkan'}
        if exist(['ipsart_' b{1}], 'file') == 3
            names{end + 1} = b{1};
            mexName = ['ipsart_' b{1}];
            fails(@() feval(mexName, ones(3), 1, 3, 4));
            fails(@() feval(mexName, ones(3), 0, 0, 2));
            fails(@() feval(mexName, 1i * ones(3), 0, 1, 1));
            fails(@() feval(mexName, sparse(eye(3)), 0, 1, 1));
        end
    end
    disp(names);
    for type = {'single', 'double'}
        x = cast(randn(29, 31) + 1i * randn(29, 31), type{1});
        if isa(x, 'double') && any(strcmp(names, 'vulkan'))
            try
                ipsart.sar.multilook(x, [1 1], 'vulkan');
            catch err
                if isempty(strfind(err.message, 'No Vulkan compute device supporting FP64'))
                    rethrow(err);
                end
                disp('Vulkan FP64 unavailable, precision rejection verified.');
                names(strcmp(names, 'vulkan')) = [];
            end
        end
        tol = 300 * eps(type{1});
        expected = ipsart.sar.multilook(x, [2 3], 'matlab');
        closeTo(expected(1, 1), sum(sum(x(1:2, 1:3))) / 6, tol);
        for b = names
            y = ipsart.sar.multilook(x, [2 3], b{1}, 7);
            closeTo(y, expected, tol);
            assert(strcmp(class(y), type{1}));
        end
        for n = 2:4
            channels = {x, conj(x), circshift(x, 2), real(x)};
            m = ipsart.polsar.fromChannels(['C' num2str(n)], channels{1:n});
            ref = ipsart.polsar.refinedLee(m, 4, 'matlab');
            for b = names
                out = ipsart.polsar.refinedLee(m, 4, b{1}, 11);
                closeTo(out.planes, ref.planes, tol);
                assert(strcmp(class(out.planes), type{1}));
            end
        end
    end
    for sign = [-1 1]
        x = repmat(2 + sign * [-ones(1, 7) ones(1, 8)], 13, 1);
        m = ipsart.polsar.fromChannels('C2', single(x), single(1i * x));
        for b = names
            out = ipsart.polsar.refinedLee(m, 4, b{1}, 5);
            closeTo(out.planes, m.planes, 1e-6);
        end
    end
    x = ones(11);
    x(6, 6) = 20;
    m = ipsart.polsar.fromChannels('C2', x, x);
    out = ipsart.polsar.refinedLee(m, 4);
    v = out.span();
    assert(v(6, 6) > 100 && v(6, 6) < 800);
    fails(@() ipsart.sar.multilook(x, [1 0]));
    fails(@() ipsart.sar.multilook(x, [2 3], 'bad'));
    clear ipsart.internal.profile;
    [~, s1] = ipsart.sar.multilook(ones(16, 16, 'single'), [2 2], 'auto', 512);
    [~, s2] = ipsart.sar.multilook(ones(20, 24, 'single'), [2 2], 'auto', 512);
    assert(strcmp(s1.key, s2.key));
    if exist('ipsart_cpu', 'file') == 3
        assert(strcmp(s1.backend, 'cpu'));
    else
        assert(strcmp(s1.backend, 'matlab'));
    end
    assert(strcmp(ipsart.internal.profile('test', [3 2 1.4], [0 0 0], 1e-6), 'cpu'));
    assert(strcmp(ipsart.internal.profile('test', [3 2 1], [0 0 1], 1e-6), 'cpu'));
    assert(strcmp(ipsart.internal.profile('test', [3 1.5 1], [0 0 0], 1e-6), 'vulkan'));
    assert(strcmp(ipsart.internal.profile('test', [3 1.49 1], [0 0 0], 1e-6), 'cpu'));
    assert(strcmp(ipsart.internal.profile('test', [3 2 1], [0 0 NaN], 1e-6), 'cpu'));
    clear ipsart.internal.profile;
end
