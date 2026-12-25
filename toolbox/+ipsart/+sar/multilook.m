function [out, metrics] = multilook(x, looks, backend, tile)
    % Mean over disjoint [rows columns] blocks. Discard incomplete blocks.
    if nargin < 3
        backend = 'auto';
    end
    if nargin < 4
        tile = 512;
    end
    validateattributes(looks, {'numeric'}, ...
                       {'real', 'vector', 'numel', 2, 'finite', 'positive', 'integer'});
    matrix = isa(x, 'ipsart.polsar.Matrix');
    if matrix
        m = x;
        x = m.planes;
    else
        ipsart.internal.image(x, 3);
    end
    isComplex = ~isreal(x);
    if isComplex
        x = cat(3, real(x), imag(x));
    end
    [out, metrics] = ipsart.internal.compute('mean', x, double(looks(:).'), backend, tile);
    if isComplex
        out = complex(out(:, :, 1:end / 2), out(:, :, end / 2 + 1:end));
    end
    if matrix
        out = m.withPlanes(out);
    end
end
