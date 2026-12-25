function out = histStretch(bands, method, varargin)
    % Display-oriented contrast stretching for real 2D/3D SAR rasters.
    if nargin < 2
        method = 'linear';
    end
    assert(isnumeric(bands) && isreal(bands) && ~isempty(bands) && ~issparse(bands) && ...
           ndims(bands) <= 3, 'Expected a dense real 2D or 3D numeric array.');
    method = lower(char(method));
    if isfloat(bands)
        outClass = class(bands);
        x = bands;
    else
        outClass = 'double';
        x = double(bands);
    end
    [h, w, p] = size(x);
    out = zeros(h, w, p, outClass);
    switch method
        case 'none'
            out = x;
        case 'linear'
            for k = 1:p
                band = x(:, :, k);
                valid = band(isfinite(band));
                if isempty(valid)
                    continue
                end
                lo = min(valid);
                hi = max(valid);
                if hi > lo
                    out(:, :, k) = (band - lo) / (hi - lo);
                end
            end
        case {'linear percent', 'percentile'}
            assert(numel(varargin) == 2, 'Provide low and high percentile bounds.');
            low = varargin{1};
            high = varargin{2};
            validateattributes(low, {'numeric'}, ...
                               {'real', 'scalar', 'finite', '>=', 0, '<=', 100});
            validateattributes(high, {'numeric'}, ...
                               {'real', 'scalar', 'finite', '>', low, '<=', 100});
            for k = 1:p
                band = x(:, :, k);
                bounds = ipsart.internal.percentile(band, [low high]);
                if all(isfinite(bounds)) && bounds(2) > bounds(1)
                    lo = cast(bounds(1), outClass);
                    span = cast(bounds(2) - bounds(1), outClass);
                    scaled = (band - lo) / span;
                    out(:, :, k) = min(1, max(0, scaled));
                end
            end
        case 'optimized linear'
            for k = 1:p
                band = x(:, :, k);
                bounds = ipsart.internal.percentile(band, [2.5 99]);
                if all(isfinite(bounds)) && bounds(2) > bounds(1)
                    span = bounds(2) - bounds(1);
                    lo = bounds(1) - 0.1 * span;
                    hi = bounds(2) + 0.5 * span;
                    scaled = (band - cast(lo, outClass)) / cast(hi - lo, outClass);
                    out(:, :, k) = min(1, max(0, scaled));
                end
            end
        case 'log'
            for k = 1:p
                band = log10(max(cast(0, outClass), x(:, :, k)) + cast(1e-12, outClass));
                valid = band(isfinite(band));
                if isempty(valid)
                    continue
                end
                lo = min(valid);
                hi = max(valid);
                if hi > lo
                    out(:, :, k) = (band - lo) / (hi - lo);
                end
            end
        otherwise
            error('ipsart:Stretch', 'Unknown stretch method: %s', method);
    end
    out(~isfinite(out)) = 0;
end
