function decompositionChecks()
    % Analytic T in its principal frame. Fig. 3.37, Lopez-Sanchez et al.,
    % Agriculture and Wetland Applications, doi:10.1007/978-3-030-56504-6_3.
    backends = {'matlab'};
    if exist('ipsart_cpu', 'file') == 3
        backends{end + 1} = 'cpu';
    end
    for backend = backends
        b = backend{1};
        for db = [-2.01 -2 -1.99 1.99 2 2.01]
            ratio = 10^(db / 10);
            p = 5 * (1 - ratio) / (1 + ratio);
            for theta = [-0.9 0 0.6]
                R = [1 0 0; 0 cos(theta) sin(theta); 0 -sin(theta) cos(theta)];
                principal = [7 p 0.25i; p 3 0.125i; -0.25i -0.125i 1];
                m = ipsart.polsar.T3(reshape(R' * principal * R, 1, 1, 3, 3));
                volume = 3.5;
                correction = 0;
                if abs(db) > 2
                    volume = 1.75 * 15 / 8;
                    correction = sign(db) * volume / 6;
                end
                S = 7 - volume / 2;
                Ps = S + (p + correction)^2 / S;
                [s, d, v, h] = ipsart.polsar.yamaguchi(m, b);
                closeTo([s d v h], [Ps 10.75 - volume - Ps volume 0.25], 1e-12);
                [s, d, v, h] = ipsart.polsar.g4u(m, b);
                Ps = Ps + 0.25^2 / S;
                closeTo([s d v h], [Ps 10.75 - volume - Ps volume 0.25], 1e-12);
            end
        end
        % Rank-one block with excess helix power resets h before computing V.
        matrix = [8 0 0; 0 4 2i; 0 -2i 1];
        m = ipsart.polsar.T3(reshape(matrix, 1, 1, 3, 3));
        [s, d, v, h] = ipsart.polsar.g4u(m, b);
        closeTo([s d v h], [6 3 4 0], 1e-13);
        % C1 = 0 and C1 > 0 with C0 < 0.
        [s, d, v, h] = ipsart.polsar.g4u(diagonal([3.125 4 1]), b);
        closeTo([s d v h], [3.125 3.125 1.875 0], 1e-13);
        [s, d, v, h] = ipsart.polsar.g4u(diagonal([3.25 4 1]), b);
        closeTo([s d v h], [1.25 3 4 0], 1e-13);
        for op = {@ipsart.polsar.g4u, @ipsart.polsar.yamaguchi}
            [s, d, v, h] = op{1}(diagonal([0 0 0]), b);
            closeTo([s d v h], [0 0 0 0], 0);
        end
        fails(@() ipsart.polsar.cloudePottier(diagonal([1 0 -1]), b));
        [H, alpha, A] = ipsart.polsar.cloudePottier(diagonal([6 3 1]), b);
        p = [0.6 0.3 0.1];
        closeTo([H alpha A], [-p * log(p') / log(3) 36 0.5], 1e-12);
    end
    if numel(backends) == 1
        return
    end
    for kind = {'single', 'double'}
        t = kind{1};
        for n = 2:4
            channels = cell(1, n);
            for j = 1:n
                channels{j} = complex(randn(18, 24, t), randn(18, 24, t));
            end
            m = ipsart.polsar.fromChannels(['C' num2str(n)], channels{:});
            m = ipsart.sar.multilook(m, [3 3], 'matlab');
            [H, a, A] = ipsart.polsar.cloudePottier(m);
            [H2, a2, A2] = ipsart.polsar.cloudePottier(m, 'cpu');
            closeTo([H a / 90 A], [H2 a2 / 90 A2], 500 * eps(t));
            if n ~= 3
                continue
            end
            for op = {@ipsart.polsar.g4u, @ipsart.polsar.yamaguchi}
                [s, d, v, h] = op{1}(m);
                [s2, d2, v2, h2] = op{1}(m, 'cpu');
                closeTo([s d v h], [s2 d2 v2 h2], 500 * eps(t));
            end
        end
    end
end
