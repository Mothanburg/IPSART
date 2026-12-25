function info = baseline(refOrbit, secOrbit, time, points, axes)
    % Interferometric baseline components, LOS vectors and incidence angles in ECEF.
    % Vector B = pSec - pRef. Parallel is B.los; perpendicular lies in zero-Doppler plane outward.
    if nargin < 5 || isempty(axes)
        axes = [6378137 6356752.314245179];
    end
    validateattributes(axes, {'double'}, {'size', [1 2], 'real', 'finite', 'positive'});
    validateattributes(points, {'double'}, {'ncols', 3, 'real', 'finite', 'nonempty'});
    n = size(points, 1);
    if isscalar(time)
        validateattributes(time, {'double'}, {'scalar', 'real', 'finite'});
        time = repmat(time, n, 1);
    else
        validateattributes(time, {'double'}, {'vector', 'numel', n, 'real', 'finite'});
        time = time(:);
    end
    [p1, v1] = refOrbit.interpolate(time);
    radius = axes([1 1 2]);

    info.vector = zeros(n, 3);
    info.los = zeros(n, 3);
    info.length = zeros(n, 1);
    info.parallel = zeros(n, 1);
    info.perpendicular = zeros(n, 1);
    info.alongTrack = zeros(n, 1);
    info.incidence = zeros(n, 1);
    info.lookAngle = zeros(n, 1);
    info.rangeRef = zeros(n, 1);
    info.rangeSec = zeros(n, 1);
    info.secondaryTime = zeros(n, 1);

    for k = 1:n
        xyz = points(k, :);
        [t2, r2] = ipsart.geometry.radarCoordinates(secOrbit, xyz);
        p2 = secOrbit.interpolate(t2);
        d = xyz - p1(k, :);
        r1 = norm(d);
        assert(r1 > 0 && norm(v1(k, :)) > 0, 'Degenerate sensor geometry.');
        los = d / r1;
        vHat = v1(k, :) / norm(v1(k, :));
        nrm = xyz ./ (radius.^2);
        nrm = nrm / norm(nrm);
        ePerp = cross(los, vHat);
        assert(norm(ePerp) > 0, 'Target lies on velocity axis.');
        ePerp = ePerp / norm(ePerp);
        if dot(ePerp, nrm) < 0
            ePerp = -ePerp;
        end
        B = p2 - p1(k, :);

        info.vector(k, :) = B;
        info.los(k, :) = los;
        info.length(k) = norm(B);
        info.parallel(k) = dot(B, los);
        info.perpendicular(k) = dot(B, ePerp);
        info.alongTrack(k) = dot(B, vHat);
        info.incidence(k) = acosd(min(1, max(-1, dot(-los, nrm))));
        info.lookAngle(k) = acosd(min(1, max(-1, dot(los, -p1(k, :) / norm(p1(k, :))))));
        info.rangeRef(k) = r1;
        info.rangeSec(k) = r2;
        info.secondaryTime(k) = t2;
    end
end
