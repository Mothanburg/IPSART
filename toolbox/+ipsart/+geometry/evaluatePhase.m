function [phase, residual] = evaluatePhase(model, time, range, reference)
    % Evaluate the unwrapped fit and optionally compare with independent solves.
    A = ipsart.internal.phaseDesign(model, time, range);
    phase = reshape(A * model.coefficients, size(time));
    if nargout > 1
        validateattributes(reference, {'double'}, {'real', 'finite', 'size', size(time)});
        residual.error = phase - reference;
        residual.rmse = sqrt(mean(residual.error(:).^2));
        residual.maxAbs = max(abs(residual.error(:)));
    end
end
