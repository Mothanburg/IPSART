function result = polsarExample()
    % Simulate reciprocal complex channels and inspect common Lee statistics.
    previous = rng(42);
    cleanup = onCleanup(@() rng(previous));
    slc = @() complex(randn(72, 96), randn(72, 96));
    C = ipsart.polsar.fromChannels('C3', slc(), slc(), slc());
    L = ipsart.sar.multilook(C, [3 2]);
    T = L.transform();
    result.direction = ipsart.polsar.leeDirection(T.span());
    [mu, variance] = ipsart.polsar.leeStatistics(T.span(), result.direction);
    result.weight = ipsart.polsar.leeWeight(mu, variance, 6);
    result.filtered = ipsart.polsar.refinedLee(T, 6);
    [result.H, result.alpha, result.A] = ipsart.polsar.cloudePottier(result.filtered);
    [result.surface, result.dbl, result.volume, result.helix] = ipsart.polsar.g4u(result.filtered);
    fprintf('Mean entropy %.4f\n', mean(result.H(:)));
end
