classdef C3 < ipsart.polsar.Matrix
    % 3-channel covariance image, height x width x 3 x 3.
    methods

        function obj = C3(a)
            obj@ipsart.polsar.Matrix(a, 3, 'C');
        end

    end
end
