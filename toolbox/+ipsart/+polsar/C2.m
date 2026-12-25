classdef C2 < ipsart.polsar.Matrix
    % 2-channel covariance image, height x width x 2 x 2.
    methods

        function obj = C2(a, varargin)
            obj@ipsart.polsar.Matrix(a, 2, 'C', varargin{:});
        end

    end
end
