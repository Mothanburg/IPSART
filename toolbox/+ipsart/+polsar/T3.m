classdef T3 < ipsart.polsar.Matrix
    % 3-channel coherency image, height x width x 3 x 3.
    methods

        function obj = T3(a)
            obj@ipsart.polsar.Matrix(a, 3, 'T');
        end

    end
end
