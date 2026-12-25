function shift = fineOffsets(coarse, scores)
    % Separable quadratic peak interpolation. Keep one-sided peaks at integers.
    assert(size(scores, 3) == size(coarse, 1) && size(coarse, 2) == 2, 'Mismatched peaks.');
    shift = coarse;
    for k = 1:size(coarse, 1)
        if any(~isfinite(coarse(k, :)))
            continue
        end
        idx = coarse(k, :) + ([size(scores, 1) size(scores, 2)] + 1) / 2;
        for axis = 1:2
            if idx(axis) <= 1 || idx(axis) >= size(scores, axis)
                continue
            end
            if axis == 1
                v = scores(idx(1) + (-1:1), idx(2), k);
            else
                v = scores(idx(1), idx(2) + (-1:1), k);
            end
            denom = v(1) - 2 * v(2) + v(3);
            if isfinite(denom) && denom < 0
                shift(k, axis) = shift(k, axis) + (v(1) - v(3)) / (2 * denom);
            end
        end
    end
end
