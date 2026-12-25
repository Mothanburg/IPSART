function [surface, dbl, volume, helix] = g4u(m, backend)
    % General four-component decomposition with unitary transformation.
    if nargin < 2
        backend = 'auto';
    end
    [surface, dbl, volume, helix] = ipsart.internal.fourPower(m, true, backend);
end
