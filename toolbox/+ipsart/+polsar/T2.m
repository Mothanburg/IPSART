classdef T2 < ipsart.polsar.Matrix
    % 2-channel coherency image, height x width x 2 x 2.
    methods

        function obj = T2(a, varargin)
            obj@ipsart.polsar.Matrix(a, 2, 'T', varargin{:});
        end

    end
end
