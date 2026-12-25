function [ms, mv, alpha, delta] = dualPolModelBased(m, polTx)
    % Experimental model-based dual-pol decomposition (Mascolo et al., 2022).
    % Requires co/cross C2 ordered as HH/HV (or HV/HH) for 'H', VV/VH (or VH/VV) for 'V'.
    assert(isa(m, 'ipsart.polsar.C2'), 'Expected an ipsart.polsar.C2 matrix.');
    polTx = upper(char(polTx));
    switch polTx
        case 'H'
            if isequal(m.channels, {'HH', 'HV'})
                coIdx = 1;
                crossIdx = 2;
            elseif isequal(m.channels, {'HV', 'HH'})
                coIdx = 2;
                crossIdx = 1;
            else
                error('ipsart:Basis', 'H-transmit model requires HH and HV channels.');
            end
        case 'V'
            if isequal(m.channels, {'VV', 'VH'})
                coIdx = 1;
                crossIdx = 2;
            elseif isequal(m.channels, {'VH', 'VV'})
                coIdx = 2;
                crossIdx = 1;
            else
                error('ipsart:Basis', 'V-transmit model requires VV and VH channels.');
            end
        otherwise
            error('ipsart:Basis', ...
                  'Invalid transmit polarization ''%s''. Expected ''H'' or ''V''.', polTx);
    end

    cCo = m.component(coIdx, coIdx);
    cCross = m.component(crossIdx, crossIdx);
    c12 = m.component(coIdx, crossIdx);
    cls = class(m.planes);

    s1 = cCo + cCross;
    s2 = cCo - cCross;
    s3 = 2 * real(c12);
    s4 = 2 * imag(c12);

    % Purely polarized residual: (s1-mv)^2 - (s2-0.5*mv)^2 - s3^2 - s4^2 = 0.
    a = cast(0.75, cls);
    b = -2 * s1 + s2;
    c = s1.^2 - s2.^2 - s3.^2 - s4.^2;
    disc = max(cast(0, cls), b.^2 - 4 * a * c);
    mv = (-b - sqrt(disc)) / (2 * a);
    mv = min(s1, max(cast(0, cls), mv));

    ms = s1 - mv;
    s2p = s2 - cast(0.5, cls) * mv;
    alpha = zeros(size(s1), cls);
    delta = zeros(size(s1), cls);
    ok = ms > 0;
    if any(ok(:))
        ratio = max(cast(-1, cls), min(cast(1, cls), s2p(ok) ./ ms(ok)));
        alpha(ok) = acosd(ratio) / 2;
        delta(ok) = atan2(s4(ok), s3(ok)) * cast(180 / pi, cls);
    end
end
