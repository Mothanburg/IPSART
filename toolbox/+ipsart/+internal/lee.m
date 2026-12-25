function out = lee(x, n, looks)
    span = x(:, :, 1);
    for k = 2:n
        span = span + x(:, :, k);
    end
    direction = ipsart.polsar.leeDirection(span);
    [mu, variance] = ipsart.polsar.leeStatistics(span, direction);
    gain = ipsart.polsar.leeWeight(mu, variance, looks);
    local = ipsart.polsar.leeStatistics(x, direction);
    out = local + gain .* (x - local);
end
