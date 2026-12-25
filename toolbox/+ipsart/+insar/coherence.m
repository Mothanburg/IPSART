function gamma = coherence(ref, sec, window, phase)
    % Complex sample coherence on valid pairs. Optionally flatten before averaging.
    if nargin < 4
        phase = 0;
    end
    validateattributes(window, {'numeric'}, {'positive', 'odd', 'integer', 'numel', 2, 'finite'});
    z = ipsart.insar.removePhase(ipsart.insar.interferogram(ref, sec), phase);
    valid = isfinite(z);
    ref(~valid) = 0;
    sec(~valid) = 0;
    z(~valid) = 0;
    cls = class(z);
    box = ones(window(1), window(2), cls);
    pRef = conv2(cast(abs(ref).^2, cls), box, 'same');
    pSec = conv2(cast(abs(sec).^2, cls), box, 'same');
    den = sqrt(pRef) .* sqrt(pSec);
    gamma = conv2(z, box, 'same') ./ den;
    gamma(den == 0) = NaN;
end
