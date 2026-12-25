function [model, residual] = fitPhase(samples, degree)
    % Total-degree polynomial fit (default degree 5) in normalized time and range.
    if nargin < 2
        degree = 5;
    end
    validateattributes(degree, {'numeric'}, {'scalar', 'integer', 'positive', 'finite'});
    coords = [samples.time(:) samples.range(:)];
    model.center = (max(coords) + min(coords)) / 2;
    model.scale = (max(coords) - min(coords)) / 2;
    model.degree = double(degree);
    assert(all(model.scale > 0), 'Time and range must both vary.');
    A = ipsart.internal.phaseDesign(model, samples.time, samples.range);
    validateattributes(samples.phase, {'double'}, {'real', 'finite', 'size', size(samples.time)});
    terms = (model.degree + 1) * (model.degree + 2) / 2;
    assert(rank(A) == terms, 'Insufficient independent samples for degree %d.', model.degree);
    model.coefficients = A \ samples.phase(:);
    [~, residual] = ...
        ipsart.geometry.evaluatePhase(model, samples.time, samples.range, samples.phase);
end
