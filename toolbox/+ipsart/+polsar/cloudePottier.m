function [H, alpha, A] = cloudePottier(m, backend)
    % Entropy, mean alpha in degrees and anisotropy.
    % Full-pol and HH/VV dual-pol transform to Pauli basis; co/cross C2 runs directly in C2.
    if m.basis == 'C' && (m.dim >= 3 || isequal(m.channels, {'HH', 'VV'}))
        m = m.transform();
    end
    if nargin < 2
        backend = 'auto';
    end

    n = m.dim;
    if ipsart.internal.useCPU(backend)
        out = ipsart_cpu(m.planes, 2, n, 1);
        H = out(:, :, 1);
        alpha = out(:, :, 2);
        A = out(:, :, 3);
        return
    end

    [h, w, ~] = size(m.planes);
    cls = class(m.planes);

    if exist('pageeig', 'builtin') || exist('pageeig', 'file')
        X = permute(reshape(m.array(), [], n, n), [2 3 1]);
        [V, D] = pageeig(X);
        N = h * w;
        diagIdx = (1:n) + (0:n - 1) * n;
        Dflat = reshape(D, n * n, N);
        [lambda, order] = sort(real(Dflat(diagIdx, :)), 1, 'descend');
        tol = 64 * eps(cls) * max(abs(lambda), [], 1);
        bad = find(lambda(end, :) < -tol, 1);
        if ~isempty(bad)
            error('ipsart:PSD', 'Negative eigenvalue at pixel %d.', bad);
        end
        lambda(lambda < tol) = 0;
        total = sum(lambda, 1);
        nz = total > 0;
        H = zeros(1, N, cls);
        alpha = H;
        A = H;
        if any(nz)
            lam = lambda(:, nz);
            p = lam ./ total(nz);
            logp = zeros(size(p), cls);
            pos = p > 0;
            logp(pos) = log(p(pos));
            H(nz) = -sum(p .* logp, 1) / cast(log(n), cls);
            v1 = abs(reshape(V(1, :, nz), n, []));
            ord = order(:, nz) + (0:size(v1, 2) - 1) * n;
            alpha(nz) = sum(acosd(min(cast(1, cls), v1(ord))) .* p, 1);
            j = min(2, n - 1);
            den = lam(j, :) + lam(j + 1, :);
            ok = lam(j, :) > 0 & den > 0;
            aVal = zeros(1, size(lam, 2), cls);
            aVal(ok) = (lam(j, ok) - lam(j + 1, ok)) ./ den(ok);
            A(nz) = aVal;
        end
        H = reshape(H, h, w);
        alpha = reshape(alpha, h, w);
        A = reshape(A, h, w);
        return
    end

    x = reshape(m.array(), [], n, n);
    H = zeros(h, w, cls);
    alpha = H;
    A = H;
    for k = 1:h * w
        [v, d] = eig(reshape(x(k, :, :), n, n));
        [lambda, order] = sort(real(diag(d)), 'descend');
        tol = 64 * eps(cls) * max(abs(lambda));
        if lambda(end) < -tol
            error('ipsart:PSD', 'Negative eigenvalue at pixel %d.', k);
        end
        lambda(lambda < tol) = 0;
        if lambda(1) == 0
            continue
        end
        p = lambda / sum(lambda);
        nz = p(p > 0);
        H(k) = -sum(nz .* log(nz)) / log(n);
        alpha(k) = acosd(min(1, abs(v(1, order)))) * p;
        j = min(2, n - 1);
        if lambda(j) > 0
            A(k) = (lambda(j) - lambda(j + 1)) / (lambda(j) + lambda(j + 1));
        end
    end
end
