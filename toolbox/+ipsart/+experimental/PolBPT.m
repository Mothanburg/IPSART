classdef PolBPT
    % Experimental four-neighbour Ward hierarchy for small patches.
    properties (SetAccess = private)
        imageSize
        children
        cost
    end
    methods

        function obj = PolBPT(m)
            [h, w, ~] = size(m.planes);
            obj.imageSize = [h w];
            n = h * w;
            x = reshape(double(m.array()), n, []);
            x(2 * n - 1, :) = x(n, :);
            weights = ones(2 * n - 1, 1);
            obj.children = zeros(n - 1, 2);
            obj.cost = zeros(n - 1, 1);
            ids = reshape(1:n, h, w);
            a = [reshape(ids(1:end - 1, :), [], 1); reshape(ids(:, 1:end - 1), [], 1)];
            b = [a(1:(h - 1) * w) + 1; a((h - 1) * w + 1:end) + h];
            edges = [a b];
            for k = 1:n - 1
                a = edges(:, 1);
                b = edges(:, 2);
                d = sum(abs(x(a, :) - x(b, :)).^2, 2) ./ (1 ./ weights(a) + 1 ./ weights(b));
                [obj.cost(k), idx] = min(d);
                pair = edges(idx, :);
                obj.children(k, :) = pair;
                weights(n + k) = sum(weights(pair));
                x(n + k, :) = weights(pair).' * x(pair, :) / weights(n + k);
                edges(ismember(edges, pair)) = n + k;
                edges(edges(:, 1) == edges(:, 2), :) = [];
                edges = unique(sort(edges, 2), 'rows');
            end
        end

        function labels = prune(obj, count)
            n = prod(obj.imageSize);
            validateattributes(count, {'numeric'}, {'scalar', 'integer', 'positive', '<=', n});
            ids = 1:2 * n - 1;
            for k = n - count:-1:1
                ids(obj.children(k, :)) = ids(n + k);
            end
            [~, ~, labels] = unique(ids(1:n));
            labels = reshape(labels, obj.imageSize);
        end

    end
end
