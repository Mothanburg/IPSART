function leeChecks()
    info = ipsart.capabilities();
    for kind = {'single', 'double'}
        t = kind{1};
        a = cast(rand(15, 17), t);
        x = sqrt(a);
        y = sqrt(1 - a + eps(t) * cast(rand(size(a)), t)) .* exp(1i * cast(randn(size(a)), t));
        m = ipsart.polsar.fromChannels('C2', x, y);
        direction = ipsart.polsar.leeDirection(m.span());
        assert(all(direction(:) == 1));
        [mu, v] = ipsart.polsar.leeStatistics(m.span(), direction);
        looks = 4.25;
        gain = ipsart.polsar.leeWeight(mu, v, looks);
        local = ipsart.polsar.leeStatistics(m.planes, direction);
        expected = local + gain .* (m.planes - local);
        closeTo(local(6, 7, 1), sum(sum(a(6:9, 4:10))) / 28, 10 * eps(t));
        for backend = {'matlab', 'cpu', 'vulkan'}
            b = backend{1};
            if ~strcmp(b, 'matlab') && ~info.(b).(t).available
                continue
            end
            out = ipsart.polsar.refinedLee(m, looks, b, 5);
            closeTo(out.planes, expected, 20 * eps(t));
        end
    end
end
