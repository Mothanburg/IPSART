function [direction, gradient] = leeDirection(span)
    % Direction codes 1:4 for +row, +column, +(row,column), +(-row,column).
    % Add four for the negative side. Replicate edges and sum rows first.
    ipsart.internal.image(span);
    assert(isreal(span), 'Expected a real SPAN image.');
    [h, w] = size(span);
    a = span(max(1, min(h, -2:h + 3)), max(1, min(w, -2:w + 3)));
    box = zeros(h + 4, w + 4, class(a));
    for c = 0:2
        for r = 0:2
            box = box + a((1:h + 4) + r, (1:w + 4) + c);
        end
    end
    center = box(3:h + 2, 3:w + 2);
    axes = [1 0; 0 1; 1 1; -1 1];
    gradient = zeros(h, w, class(a));
    direction = ones(h, w);
    for k = 1:4
        dy = axes(k, 1);
        dx = axes(k, 2);
        plus = box((3:h + 2) + 2 * dy, (3:w + 2) + 2 * dx);
        minus = box((3:h + 2) - 2 * dy, (3:w + 2) - 2 * dx);
        delta = abs(plus - minus);
        tol = 32 * eps(class(a)) * max(abs(center), max(abs(plus), abs(minus)));
        take = k == 1 | delta > gradient + tol;
        gradient(take) = delta(take);
        side = abs(plus - center) > abs(minus - center) + tol;
        direction(take) = k + 4 * side(take);
    end
end
