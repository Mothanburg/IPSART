classdef Matrix
    % Hermitian images packed as real diagonals and upper (real,imag) pairs.
    properties (SetAccess = private)
        planes
        dim
        basis
        channels
    end
    methods

        function obj = Matrix(a, n, basis, channels)
            ipsart.internal.image(a, 4);
            [h, w, p, q] = size(a);
            if p ~= n || q ~= n
                error('ipsart:Shape', 'Expected height x width x %d x %d.', n, n);
            end
            tol = 32 * eps(class(a)) * max(max(abs(a), [], 4), [], 3);
            obj.dim = n;
            obj.basis = basis;
            if n == 2
                if nargin < 4
                    channels = {'HH', 'VV'};
                end
                if isstring(channels)
                    channels = cellstr(channels);
                end
                assert(iscellstr(channels) && numel(channels) == 2 && ...
                       all(ismember(channels, {'HH', 'HV', 'VH', 'VV'})) && ...
                       ~strcmp(channels{1}, channels{2}), 'Expected two distinct H/V channels.');
                obj.channels = reshape(channels, 1, 2);
                if basis == 'T' && ~isequal(obj.channels, {'HH', 'VV'})
                    error('ipsart:Basis', 'T2 requires ordered HH,VV channels.');
                end
            elseif n == 3
                obj.channels = {'HH', 'HV', 'VV'};
            else
                obj.channels = {'HH', 'HV', 'VH', 'VV'};
            end
            obj.planes = zeros(h, w, n * n, class(a));
            k = n;
            for i = 1:n
                for j = i:n
                    v = a(:, :, i, j);
                    err = abs(v - conj(a(:, :, j, i)));
                    if any(err(:) > tol(:))
                        error('ipsart:Hermitian', 'Input must be Hermitian at each pixel.');
                    end
                    if i == j
                        obj.planes(:, :, i) = real(v);
                    else
                        obj.planes(:, :, k + 1) = real(v);
                        obj.planes(:, :, k + 2) = imag(v);
                        k = k + 2;
                    end
                end
            end
        end

        function sz = imageSize(obj)
            sz = [size(obj.planes, 1) size(obj.planes, 2)];
        end

        function out = withPlanes(obj, x)
            ipsart.internal.image(x, 3);
            assert(isreal(x) && size(x, 3) == obj.dim^2, 'Invalid packed components.');
            out = obj;
            out.planes = x;
        end

        function out = crop(obj, rows, cols)
            out = obj.withPlanes(obj.planes(rows, cols, :));
        end

        function out = castPrecision(obj, cls)
            cls = char(cls);
            assert(any(strcmp(cls, {'single', 'double'})), 'Expected single or double.');
            out = obj.withPlanes(cast(obj.planes, cls));
        end

        function x = component(obj, i, j)
            n = obj.dim;
            validateattributes([i j], {'numeric'}, {'integer', 'positive', 'numel', 2, '<=', n});
            if i == j
                x = obj.planes(:, :, i);
            elseif i > j
                x = conj(obj.component(j, i));
            else
                k = n + (i - 1) * (2 * n - i) + 2 * (j - i) - 1;
                x = complex(obj.planes(:, :, k), obj.planes(:, :, k + 1));
            end
        end

        function a = array(obj)
            n = obj.dim;
            a = zeros(size(obj.planes, 1), size(obj.planes, 2), n, n, class(obj.planes));
            for i = 1:n
                for j = i:n
                    x = obj.component(i, j);
                    a(:, :, i, j) = x;
                    a(:, :, j, i) = conj(x);
                end
            end
        end

        function s = span(obj)
            s = obj.planes(:, :, 1);
            for k = 2:obj.dim
                s = s + obj.planes(:, :, k);
            end
        end

        function out = transform(obj)
            % Change between lexicographic and Pauli bases on packed real planes.
            n = obj.dim;
            switch n
                case 2
                    if ~isequal(obj.channels, {'HH', 'VV'})
                        error('ipsart:Basis', 'Pauli conversion requires ordered HH,VV channels.');
                    end
                    u = [1 1; 1 -1] / sqrt(2);
                case 3
                    u = [1 0 1; 1 0 -1; 0 sqrt(2) 0] / sqrt(2);
                case 4
                    u = [1 0 0 1; 1 0 0 -1; 0 1 1 0; 0 1i -1i 0] / sqrt(2);
            end
            target = 'T';
            if obj.basis == 'T'
                target = 'C';
                u = u';
            end
            M = packedBasisMatrix(u, n);
            cls = class(obj.planes);
            [h, w, ~] = size(obj.planes);
            y = reshape(reshape(obj.planes, [], n * n) * cast(M.', cls), h, w, n * n);
            out = feval(['ipsart.polsar.' target num2str(n)], zeros(1, 1, n, n, cls));
            out = out.withPlanes(y);
        end

    end
end

function M = packedBasisMatrix(u, n)
    M = zeros(n * n, n * n);
    col = 0;
    for i = 1:n
        E = zeros(n, n);
        E(i, i) = 1;
        col = col + 1;
        M(:, col) = packHermitian(u * E * u', n);
    end
    for i = 1:n
        for j = i + 1:n
            E = zeros(n, n);
            E(i, j) = 1;
            E(j, i) = 1;
            col = col + 1;
            M(:, col) = packHermitian(u * E * u', n);
            E = zeros(n, n);
            E(i, j) = 1i;
            E(j, i) = -1i;
            col = col + 1;
            M(:, col) = packHermitian(u * E * u', n);
        end
    end
end

function v = packHermitian(A, n)
    v = zeros(n * n, 1);
    k = n;
    for i = 1:n
        v(i) = real(A(i, i));
        for j = i + 1:n
            v(k + 1) = real(A(i, j));
            v(k + 2) = imag(A(i, j));
            k = k + 2;
        end
    end
end
