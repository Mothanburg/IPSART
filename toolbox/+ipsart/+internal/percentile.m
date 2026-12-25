function value = percentile(x, p)
    % Linear-interpolated percentile without Statistics Toolbox.
    validateattributes(p, {'numeric'}, {'real', 'finite', '>=', 0, '<=', 100, 'nonempty'});
    v = double(x(isfinite(x)));
    if isempty(v)
        value = nan(size(p));
        return
    end
    v = sort(v(:));
    n = numel(v);
    pos = double(p(:)) / 100 * n + 0.5;
    pos = min(n, max(1, pos));
    lo = floor(pos);
    hi = ceil(pos);
    value = reshape(v(lo) + (pos - lo) .* (v(hi) - v(lo)), size(p));
end
