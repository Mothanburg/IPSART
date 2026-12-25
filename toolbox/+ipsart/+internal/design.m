function A = design(model, points)
    x = (points - model.center) ./ model.scale;
    A = ones(size(points, 1), 1);
    if model.degree >= 1
        A = [A x];
    end
    if model.degree == 2
        A = [A x.^2 x(:, 1) .* x(:, 2)];
    end
end
