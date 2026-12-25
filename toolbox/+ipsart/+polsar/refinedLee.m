function [out, metrics] = refinedLee(m, looks, backend, tile)
    % Apply a common span-derived 7x7 directional filter to every component.
    if nargin < 3
        backend = 'auto';
    end
    if nargin < 4
        tile = 512;
    end
    validateattributes(looks, {'numeric'}, {'real', 'scalar', 'finite', 'positive'});
    [x, metrics] = ipsart.internal.compute('lee', m.planes, [m.dim double(looks)], backend, tile);
    out = m.withPlanes(x);
end
