function gain = leeWeight(mu, variance, looks)
    % Common gain from local SPAN statistics for positive real ENL looks.
    ipsart.internal.image(mu);
    ipsart.internal.image(variance);
    assert(isreal(mu) && isreal(variance) && isequal(size(mu), size(variance)) && ...
           all(variance(:) >= 0), 'Invalid local statistics.');
    validateattributes(looks, {'numeric'}, {'real', 'scalar', 'finite', 'positive'});
    looks = cast(looks, class(mu));
    gain = zeros(size(mu), class(mu));
    ok = variance > 0;
    gain(ok) = max(0, (looks - mu(ok).^2 ./ variance(ok)) / (looks + 1));
end
