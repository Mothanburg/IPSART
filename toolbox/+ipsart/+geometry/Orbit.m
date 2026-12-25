classdef Orbit
    % ECEF samples in metres and m/s. Epochs are seconds on one time axis.
    properties (SetAccess = private)
        time
        position
        velocity
        method
    end
    methods

        function obj = Orbit(t, p, v, method)
            if nargin < 4
                method = 'hermite';
            end
            validateattributes(t, {'double'}, {'vector', 'real', 'finite'});
            validateattributes(p, {'double'}, {'size', [numel(t) 3], 'real', 'finite'});
            validateattributes(v, {'double'}, {'size', size(p), 'real', 'finite'});
            method = lower(char(method));
            assert(any(strcmp(method, {'hermite', 'lagrange'})), ...
                   'Expected hermite or lagrange interpolation.');
            [t, idx] = sort(t(:));
            assert(numel(t) >= 2 && all(diff(t) > 0), 'Need distinct orbit epochs.');
            obj.time = t;
            obj.position = p(idx, :);
            obj.velocity = v(idx, :);
            obj.method = method;
        end

        function [pos, vel, acc] = interpolate(obj, t, method)
            % Cubic Hermite or local high-order Lagrange interpolation with derivatives.
            if nargin < 3
                method = obj.method;
            end
            method = lower(char(method));
            assert(any(strcmp(method, {'hermite', 'lagrange'})), ...
                   'Expected hermite or lagrange interpolation.');
            attrs = {'real', 'finite', 'vector', '>=', obj.time(1), '<=', obj.time(end)};
            validateattributes(t, {'double'}, attrs);

            t = t(:);
            n = numel(obj.time);
            k = interp1(obj.time, (1:n)', t, 'previous');
            k = min(k, n - 1);
            if strcmp(method, 'hermite')
                dt = obj.time(k + 1) - obj.time(k);
                s = (t - obj.time(k)) ./ dt;
                p = obj.position(k, :);
                v = obj.velocity(k, :);
                w = obj.velocity(k + 1, :);
                d = (obj.position(k + 1, :) - p) ./ dt;
                b = 3 * d - 2 * v - w;
                c = v + w - 2 * d;
                pos = p + dt .* s .* (v + s .* (b + s .* c));
                vel = v + s .* (2 * b + 3 * s .* c);
                acc = (2 * b + 6 * s .* c) ./ dt;
                return
            end
            m = min(n, 8);
            starts = max(1, min(n - m + 1, k - floor(m / 2) + 1));
            pos = zeros(numel(t), 3);
            vel = pos;
            acc = pos;
            uniqueStarts = unique(starts);
            powers = 0:m - 1;
            d1 = (1:m - 1)';
            d2 = ((2:m - 1) .* (1:m - 2))';
            for idxStart = uniqueStarts(:).'
                mask = starts == idxStart;
                win = idxStart:(idxStart + m - 1);
                tw = obj.time(win);
                mid = (tw(1) + tw(end)) / 2;
                half = (tw(end) - tw(1)) / 2;
                un = (tw - mid) / half;
                V = bsxfun(@power, un, powers);
                coef = V \ obj.position(win, :);
                u = (t(mask) - mid) / half;
                pos(mask, :) = bsxfun(@power, u, powers) * coef;
                vel(mask, :) = (bsxfun(@power, u, 0:m - 2) * ...
                                bsxfun(@times, coef(2:end, :), d1)) / half;
                if m >= 3
                    acc(mask, :) = (bsxfun(@power, u, 0:m - 3) * ...
                                    bsxfun(@times, coef(3:end, :), d2)) / (half * half);
                end
            end
        end

    end
end
