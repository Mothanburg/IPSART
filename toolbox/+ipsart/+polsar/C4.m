classdef C4 < ipsart.polsar.Matrix
    % 4-channel covariance image, height x width x 4 x 4.
    methods

        function obj = C4(a)
            obj@ipsart.polsar.Matrix(a, 4, 'C');
        end

    end
end
