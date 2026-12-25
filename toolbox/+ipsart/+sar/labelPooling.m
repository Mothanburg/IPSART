function out = labelPooling(image, labels, method)
    % Pool 2D image values over positive integer region labels 1..N.
    if nargin < 3
        method = @mean;
    end
    assert(ismatrix(image) && isnumeric(image) && ~isempty(image) && ~issparse(image), ...
           'Expected a dense 2D numeric image.');
    validateattributes(labels, {'numeric'}, {'size', size(image), 'integer', 'positive', 'finite'});
    assert(isa(method, 'function_handle'), 'Expected a function handle for method.');
    n = double(max(labels(:)));
    vals = accumarray(double(labels(:)), image(:), [n 1], method);
    out = reshape(vals(labels), size(image));
end
