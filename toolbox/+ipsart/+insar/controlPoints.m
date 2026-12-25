function points = controlPoints(slc, spacing, margin)
    % Select textured locations on a regular grid with full search support.
    ipsart.internal.image(slc);
    validateattributes(spacing, {'numeric'}, {'scalar', 'integer', 'positive', 'finite'});
    validateattributes(margin, {'numeric'}, {'scalar', 'integer', 'positive', 'finite'});
    rows = 1 + margin:spacing:size(slc, 1) - margin;
    cols = 1 + margin:spacing:size(slc, 2) - margin;
    [r, c] = ndgrid(rows, cols);
    points = [r(:) c(:)];
    keep = false(numel(r), 1);
    for k = 1:numel(r)
        chip = abs(slc(r(k) + (-1:1), c(k) + (-1:1)));
        keep(k) = max(chip(:)) > min(chip(:));
    end
    points = points(keep, :);
end
