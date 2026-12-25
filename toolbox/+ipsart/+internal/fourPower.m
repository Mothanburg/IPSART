function [surface, dbl, volume, helix] = fourPower(m, general, backend)
    assert(m.dim == 3, 'Expected C3 or T3.');
    if m.basis == 'C'
        m = m.transform();
    end
    if ipsart.internal.useCPU(backend)
        out = ipsart_cpu(m.planes, 3 + double(general), 3, 1);
        surface = out(:, :, 1);
        dbl = out(:, :, 2);
        volume = out(:, :, 3);
        helix = out(:, :, 4);
        return
    end

    a = m.component(1, 1);
    b = m.component(2, 2);
    c = m.component(3, 3);
    z = m.component(2, 3);
    total = a + b + c;

    % Real Jacobi rotation of the 2,3 block, largest eigenvalue first.
    angle2 = atan2(2 * real(z), b - c) / 2;
    x = m.component(1, 2);
    y = m.component(1, 3);
    p = x .* cos(angle2) + y .* sin(angle2);
    q = y .* cos(angle2) - x .* sin(angle2);
    c = max(0, (b + c - hypot(b - c, 2 * real(z))) / 2);
    b = total - a - c;

    helix = 2 * abs(imag(z));
    helix(helix > 2 * c) = 0;
    if general
        dipole = a - b + 7 * c / 8 + helix / 16 > 0;
        corr = p + q;
    else
        dipole = a > b - helix / 2;
        corr = p;
    end

    % Compare the VV/HH power ratio in linear units, avoiding log(0).
    vv = a + b - 2 * real(p);
    hh = a + b + 2 * real(p);
    % Include exact thresholds despite rotation and ratio roundoff.
    tol = 16 * eps(class(a)) * max(abs(vv), abs(hh));
    low = dipole & vv < hh * 10^(-0.2) - tol;
    high = dipole & vv > hh * 10^0.2 + tol;

    v = 2 * c - helix;
    volume = 2 * v;
    volume(low | high) = (15 / 8) * v(low | high);
    volume(~dipole) = (15 / 16) * v(~dipole);
    volume = min(total - helix, volume);
    corr(low) = corr(low) - volume(low) / 6;
    corr(high) = corr(high) + volume(high) / 6;

    s = a;
    s(dipole) = a(dipole) - volume(dipole) / 2;
    remaining = total - helix - volume;
    d = remaining - s;
    odd = dipole & 2 * a + helix > total;
    surface = s;
    idx = odd & s > 0;
    surface(idx) = s(idx) + abs(corr(idx)).^2 ./ s(idx);
    idx = ~odd & d > 0;
    surface(idx) = s(idx) - abs(corr(idx)).^2 ./ d(idx);
    surface = min(remaining, max(0, surface));
    dbl = remaining - surface;
end
