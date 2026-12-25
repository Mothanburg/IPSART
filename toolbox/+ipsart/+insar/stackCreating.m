function varargout = stackCreating(ref, refPoint, varargin)
    % Pre-stack SAR SLCs by integer tie-point shifts onto their common overlap.
    % [refOut,secOut1,...] = ipsart.insar.stackCreating(ref,refPoint,sec1,secPoint1,...)
    assert(~isempty(ref) && ndims(ref) <= 3 && ~issparse(ref) && isnumeric(ref), ...
           'Expected a dense 2D or 3D reference image.');
    validateattributes(refPoint, {'numeric'}, {'vector', 'numel', 2, 'integer', 'finite'});
    assert(numel(varargin) >= 2 && mod(numel(varargin), 2) == 0, ...
           'Supply one or more (secondary, secondaryPoint) pairs.');
    refPoint = double(refPoint(:).');
    count = numel(varargin) / 2;
    secs = cell(1, count);
    offsets = zeros(count, 2);
    secSizes = zeros(count, 2);
    for k = 1:count
        sec = varargin{2 * k - 1};
        pt = varargin{2 * k};
        assert(~isempty(sec) && ndims(sec) <= 3 && ~issparse(sec) && isnumeric(sec), ...
               'Expected dense 2D or 3D secondary images.');
        validateattributes(pt, {'numeric'}, {'vector', 'numel', 2, 'integer', 'finite'});
        secs{k} = sec;
        offsets(k, :) = double(pt(:).') - refPoint;
        secSizes(k, :) = [size(sec, 1) size(sec, 2)];
    end
    rStart = max([1; 1 - offsets(:, 1)]);
    rEnd = min([size(ref, 1); secSizes(:, 1) - offsets(:, 1)]);
    cStart = max([1; 1 - offsets(:, 2)]);
    cEnd = min([size(ref, 2); secSizes(:, 2) - offsets(:, 2)]);
    if rStart > rEnd || cStart > cEnd
        error('ipsart:Overlap', 'Images have no common overlapping region.');
    end
    varargout = cell(1, count + 1);
    varargout{1} = struct('image', ref(rStart:rEnd, cStart:cEnd, :), ...
                          'rowSkip', rStart - 1, 'colSkip', cStart - 1);
    for k = 1:count
        sr = (rStart + offsets(k, 1)):(rEnd + offsets(k, 1));
        sc = (cStart + offsets(k, 2)):(cEnd + offsets(k, 2));
        varargout{k + 1} = struct('image', secs{k}(sr, sc, :), ...
                                  'rowSkip', sr(1) - 1, 'colSkip', sc(1) - 1);
    end
end
