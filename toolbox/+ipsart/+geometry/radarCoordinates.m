function [t, range] = radarCoordinates(orbit, xyz)
    % Find a bracketed zero-Doppler crossing on one acquisition arc.
    validateattributes(xyz, {'double'}, {'real', 'finite', 'size', [1 3]});
    lo = orbit.time(1);
    hi = orbit.time(end);
    f0 = dot(orbit.position(1, :) - xyz, orbit.velocity(1, :));
    f1 = dot(orbit.position(end, :) - xyz, orbit.velocity(end, :));
    if f0 == 0
        t = lo;
    elseif f1 == 0
        t = hi;
    elseif sign(f0) == sign(f1)
        error('ipsart:Coverage', 'No bracketed zero-Doppler crossing.');
    else
        t = lo + (hi - lo) / 2;
    end
    for iter = 1:60
        [p, v, a] = orbit.interpolate(t);
        d = p - xyz;
        f = dot(v, d);
        if norm(v) == 0
            break
        end
        if abs(f) / norm(v) <= max(1e-6, 2 * eps(t) * norm(v))
            range = norm(d);
            return
        end
        if sign(f) == sign(f0)
            lo = t;
        else
            hi = t;
        end
        next = t - f / (dot(v, v) + dot(a, d));
        if ~(next > lo && next < hi)
            next = lo + (hi - lo) / 2;
        end
        t = next;
    end
    error('ipsart:Doppler', 'Zero-Doppler solve did not converge.');
end
