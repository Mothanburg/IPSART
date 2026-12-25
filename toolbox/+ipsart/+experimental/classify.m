function labels = classify(m, labels, method, looks, iterations)
    % Experimental Wishart or texture-mixture classification from positive labels.
    if nargin < 3
        method = 'wishart';
    end
    if nargin < 4
        looks = 1;
    end
    if nargin < 5
        iterations = 20;
    end
    validateattributes(looks, {'numeric'}, {'real', 'positive', 'scalar', 'finite'});
    validateattributes(iterations, {'numeric'}, {'integer', 'positive', 'scalar', 'finite'});
    assert(any(strcmp(method, {'wishart', 'g0'})), 'Unknown classifier.');
    [h, w, ~] = size(m.planes);
    validateattributes(labels, {'numeric'}, {'integer', 'positive', 'size', [h w], 'finite'});
    n = m.dim;
    x = reshape(double(m.array()), [], n * n);
    power = double(m.span());
    classes = unique(labels(:)).';
    for iter = 1:iterations
        best = inf(h, w);
        next = labels;
        for id = classes
            mask = labels == id;
            if ~any(mask(:))
                continue
            end
            center = reshape(mean(x(mask(:), :), 1), n, n);
            center = center + max(1e-12, real(trace(center)) * 1e-6) * eye(n);
            logdet = 2 * sum(log(diag(chol(center))));
            precision = center \ eye(n);
            distance = reshape(real(x * reshape(precision.', [], 1)), h, w);
            score = logdet + distance;
            if strcmp(method, 'g0')
                % Inverse-gamma texture of unit mean. Estimate excess span variance.
                speckle = real(trace(center * center) / trace(center)^2) / looks;
                cv2 = var(power(mask)) / max(realmin, mean(power(mask))^2);
                if cv2 > speckle + 1e-5
                    shape = 2 + (1 + speckle) / (cv2 - speckle);
                    scale = shape - 1;
                    term = (shape + n * looks) * log(scale + looks * distance) - ...
                           shape * log(scale) + gammaln(shape) - gammaln(shape + n * looks);
                    score = logdet + term / looks;
                end
            end
            improve = score < best;
            best(improve) = score(improve);
            next(improve) = id;
        end
        if isequal(labels, next)
            break
        end
        labels = next;
    end
end
