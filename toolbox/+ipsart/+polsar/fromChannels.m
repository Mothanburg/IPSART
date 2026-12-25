function out = fromChannels(kind, varargin)
    % HH,VV for C2/T2. HH,HV,VV (reciprocal) or HH,HV,VH,VV for C3/T3.
    kind = char(kind);
    assert(any(strcmp(kind, {'C2', 'C3', 'C4', 'T2', 'T3', 'T4'})), 'Unknown polarimetric basis.');
    n = str2double(kind(2));
    metadata = {};
    if n == 2 && numel(varargin) == 3
        metadata = varargin(3);
        varargin = varargin(1:2);
    end
    for k = 1:numel(varargin)
        ipsart.internal.image(varargin{k});
        assert(isequal(size(varargin{1}), size(varargin{k})) && ...
               strcmp(class(varargin{1}), class(varargin{k})), 'Channels must match.');
    end
    if n == 3 && numel(varargin) == 4
        varargin = {varargin{1}, (varargin{2} + varargin{3}) / 2, varargin{4}};
    end
    assert(numel(varargin) == n, 'Wrong number of scattering channels.');
    if n == 3
        varargin{2} = sqrt(2) * varargin{2};
    end
    v = cat(3, varargin{:});
    a = v .* conj(reshape(v, size(v, 1), size(v, 2), 1, n));
    out = feval(['ipsart.polsar.C' kind(2)], a, metadata{:});
    if kind(1) == 'T'
        out = out.transform();
    end
end
