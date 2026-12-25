function closeTo(x, y, tolerance)
    assert(isequal(size(x), size(y)) && all(abs(x(:) - y(:)) <= tolerance), ...
           'Difference exceeds tolerance %g (max %g).', tolerance, max(abs(x(:) - y(:))));
end
