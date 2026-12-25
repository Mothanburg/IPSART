function keep = inliers(shifts, quality, minScore, scale)
    % Reject unreliable matches and componentwise median absolute deviation outliers.
    if nargin < 3
        minScore = 0.3;
    end
    if nargin < 4
        scale = 3.5;
    end
    assert(isequal(size(quality), [size(shifts, 1) 1]) && size(shifts, 2) == 2, 'Invalid matches.');
    keep = all(isfinite(shifts), 2) & isfinite(quality) & quality >= minScore;
    if ~any(keep)
        return
    end
    delta = abs(shifts - median(shifts(keep, :), 1));
    sigma = 1.4826 * median(delta(keep, :), 1);
    keep = keep & all(delta <= max(0.25, scale * sigma), 2);
end
