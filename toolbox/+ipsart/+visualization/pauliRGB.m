function rgb = pauliRGB(m, scale)
    % Pauli amplitude RGB (double bounce, cross-pol, surface) for C3/T3/C4/T4.
    % scale: 'max' (default, common peak), 'percentile' (2-98% per channel) or 'log'.
    if nargin < 2
        scale = 'max';
    end
    assert(m.dim == 3 || m.dim == 4, 'Expected C3, T3, C4 or T4.');
    if m.basis == 'C'
        m = m.transform();
    end
    rgb = sqrt(max(0, m.planes(:, :, [2 3 1])));
    switch lower(char(scale))
        case 'max'
            peak = max(rgb(:));
            if peak > 0
                rgb = rgb / peak;
            end
        case 'percentile'
            rgb = ipsart.visualization.histStretch(rgb, 'percentile', 2, 98);
        case 'log'
            rgb = ipsart.visualization.histStretch(rgb, 'log');
        otherwise
            error('ipsart:Scale', 'Expected max, percentile or log.');
    end
end
