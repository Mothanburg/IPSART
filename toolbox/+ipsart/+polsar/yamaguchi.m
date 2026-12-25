function [surface, dbl, volume, helix] = yamaguchi(m, backend)
    % Rotated four-component model with extended volume scattering.
    if nargin < 2
        backend = 'auto';
    end
    [surface, dbl, volume, helix] = ipsart.internal.fourPower(m, false, backend);
end
