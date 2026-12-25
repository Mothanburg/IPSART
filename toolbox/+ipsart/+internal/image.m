function image(x, maxDims)
    % Require dense floating-point samples. Permit complex coherent signals.
    if nargin < 2
        maxDims = 2;
    end
    if ~isfloat(x) || isempty(x) || issparse(x) || ndims(x) > maxDims || any(~isfinite(x(:)))
        error('ipsart:Image', 'Expected finite dense single or double samples.');
    end
end
