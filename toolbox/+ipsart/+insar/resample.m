function [aligned,offsets] = resample(sec,model,sz)
% Bilinear interpolation of the complex SLC. Exterior pixels are NaN.
ipsart.internal.image(sec);
validateattributes(sz,{'numeric'},{'numel',2,'integer','finite','positive'});
[r,c] = ndgrid(1:sz(1),1:sz(2));
A = ipsart.internal.design(model,[r(:) c(:)]);
offsets = reshape(A*model.coefficients,[sz(:).' 2]);
aligned = interp2(sec,c+offsets(:,:,2),r+offsets(:,:,1),'linear',NaN);
end
