function [mu, variance] = leeStatistics(x, direction)
    % Directional means over 28 samples and optional sample variances.
    ipsart.internal.image(x, 3);
    [h, w, p] = size(x);
    validateattributes(direction, {'double'}, {'size', [h w], 'integer', '>=', 1, '<=', 8});
    assert(isreal(x), 'Supply real planes.');
    axes = [1 0; 0 1; 1 1; -1 1];
    axes = [axes; -axes];
    mu = zeros(size(x), class(x));
    if nargout > 1
        variance = mu;
    end
    for k = 1:8
        ids = find(direction == k);
        if isempty(ids)
            continue
        end
        [rr, cc] = ind2sub([h w], ids(:));
        acc = zeros(numel(ids), p, class(x));
        if nargout > 1
            diffSum = acc;
            squares = acc;
        end
        planes = ids(:) + (0:p - 1) * h * w;
        base = reshape(x(planes), size(planes));
        for c = -3:3
            for r = -3:3
                if r * axes(k, 1) + c * axes(k, 2) < 0
                    continue
                end
                idx = max(1, min(h, rr + r)) + (max(1, min(w, cc + c)) - 1) * h;
                values = reshape(x(idx + (0:p - 1) * h * w), size(planes));
                acc = acc + values;
                if nargout > 1
                    delta = values - base;
                    diffSum = diffSum + delta;
                    squares = squares + delta .* delta;
                end
            end
        end
        mu(planes) = acc / 28;
        if nargout > 1
            variance(planes) = max(0, (squares - diffSum .* (diffSum / 28)) / 27);
        end
    end
end
