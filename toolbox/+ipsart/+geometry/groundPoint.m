function xyz = groundPoint(orbit, t, range, seed, axes, height)
    % Intersect zero Doppler, slant range in metres and ellipsoid + geodetic height.
    % Seed selects the look side. height defaults to 0 (flat-earth ellipsoid).
    if nargin < 5 || isempty(axes)
        axes = [6378137 6356752.314245179];
    end
    if nargin < 6
        height = 0;
    end
    validateattributes(axes, {'double'}, {'size', [1 2], 'real', 'finite', 'positive'});
    validateattributes(height, {'double'}, {'scalar', 'real', 'finite'});
    validateattributes(seed, {'double'}, {'size', [1 3], 'real', 'finite'});
    validateattributes(range, {'double'}, {'scalar', 'finite', 'real', 'positive'});
    assert(isscalar(t), 'Expected one azimuth epoch.');
    [p, v] = orbit.interpolate(t);
    assert(norm(v) > 0, 'Stationary sensor.');
    v = v / norm(v);
    xyz = seed;
    for iter = 1:30
        d = xyz - p;
        dist = norm(d);
        if dist == 0
            break
        end
        [hCur, normal] = geodeticHeightAndNormal(xyz, axes);
        % All three residuals are in metres and all Jacobian rows are unit vectors.
        f = [dot(v, d); dist - range; hCur - height];
        J = [v; d / dist; normal];
        if ~all(isfinite(J(:))) || rcond(J) < 1e-12
            break
        end
        if norm(f, inf) < 1e-8
            return
        end
        xyz = xyz - (J \ f).';
    end
    error('ipsart:Location', 'Singular or nonconvergent range-Doppler intersection.');
end

function [h, normal] = geodeticHeightAndNormal(xyz, axes)
    a = axes(1);
    b = axes(2);
    e2 = 1 - (b / a)^2;
    rho = hypot(xyz(1), xyz(2));
    z = xyz(3);
    if rho < 1e-12 * a
        if z == 0
            h = NaN;
            normal = [NaN NaN NaN];
            return
        end
        s = sign(z);
        h = abs(z) - b;
        normal = [0 0 s];
        return
    end
    phi = atan2(z, rho * (1 - e2));
    for k = 1:6
        sp = sin(phi);
        N = a / sqrt(1 - e2 * sp * sp);
        phi = atan2(z + e2 * N * sp, rho);
    end
    sp = sin(phi);
    cp = cos(phi);
    N = a / sqrt(1 - e2 * sp * sp);
    if abs(cp) > abs(sp)
        h = rho / cp - N;
    else
        h = z / sp - N * (1 - e2);
    end
    normal = [cp * xyz(1) / rho, cp * xyz(2) / rho, sp];
end
