classdef T4 < ipsart.polsar.Matrix
    % 4-channel coherency image, height x width x 4 x 4.
    methods

        function obj = T4(a)
            obj@ipsart.polsar.Matrix(a, 4, 'T');
        end

    end
end
