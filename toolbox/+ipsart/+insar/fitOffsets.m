function model = fitOffsets(points, shifts, degree)
    % Two least-squares polynomials on centered, scaled [row column] coordinates.
    if nargin < 3
        degree = 1;
    end
    validateattributes(degree, {'numeric'}, {'integer', 'scalar', '>=', 0, '<=', 2});
    validateattributes(points, {'double'}, {'finite', 'real', 'nonempty', 'ncols', 2});
    validateattributes(shifts, {'double'}, {'finite', 'real', 'size', size(points)});
    model.center = mean(points, 1);
    model.scale = max(1, std(points, 0, 1));
    model.degree = degree;
    A = ipsart.internal.design(model, points);
    assert(rank(A) == size(A, 2), 'Insufficient independent control points.');
    model.coefficients = A \ shifts;
end
