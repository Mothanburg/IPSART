function out = removePhase(z, phase)
    % Subtract an unwrapped or wrapped phase in radians.
    assert(isfloat(z) && isfloat(phase) && isreal(phase) && ...
           (isscalar(phase) || isequal(size(z), size(phase))), 'Invalid interferogram or phase.');
    out = z .* exp(-1i * cast(phase, class(z)));
end
