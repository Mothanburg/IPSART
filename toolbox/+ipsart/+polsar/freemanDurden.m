function [surface, dbl, volume] = freemanDurden(m)
    % Random dipoles plus surface and double bounce, output in linear power.
    assert(m.dim == 3, 'Expected C3 or T3.');
    if m.basis == 'T'
        m = m.transform();
    end
    total = m.span();
    volume = min(total, 4 * m.component(2, 2));
    hh = m.component(1, 1) - 3 * volume / 8;
    vv = m.component(3, 3) - 3 * volume / 8;
    z = m.component(1, 3) - volume / 8;
    % The weaker term carries twice its coefficient (alpha=-1 or beta=1).
    remaining = total - volume;
    den = remaining + 2 * abs(real(z));
    weak = zeros(size(total), class(total));
    ok = hh > 0 & vv > 0 & den > 0;
    weak(ok) = 2 * max(0, hh(ok) .* vv(ok) - abs(z(ok)).^2) ./ den(ok);
    surface = weak;
    odd = real(z) > 0;
    surface(odd) = remaining(odd) - weak(odd);
    dbl = remaining - surface;
end
