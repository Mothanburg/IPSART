function [aligned,offsets] = resample(sec,model,sz,method,radius)
% Linear or Hann-windowed sinc interpolation of the complex SLC. Exterior pixels are NaN.
if nargin<4, method = 'linear'; end
if nargin<5, radius = 8; end
ipsart.internal.image(sec);
validateattributes(sz,{'numeric'},{'numel',2,'integer','finite','positive'});
[r,c] = ndgrid(1:sz(1),1:sz(2));
A = ipsart.internal.design(model,[r(:) c(:)]);
offsets = reshape(A*model.coefficients,[sz(:).' 2]);
r = r+offsets(:,:,1);
c = c+offsets(:,:,2);
switch char(method)
    case 'linear'
        aligned = interp2(sec,c,r,'linear',NaN);
    case 'sinc'
        validateattributes(radius,{'double'},{'scalar','integer','positive','finite'});
        aligned = nan(size(r),class(sec));
        if ~isreal(sec), aligned = complex(aligned); end
        valid = find(r>=1 & c>=1 & r<=size(sec,1) & c<=size(sec,2));
        for start = 1:8192:numel(valid)
            ix = valid(start:min(end,start+8191));
            ix = ix(:);
            [row,wr] = taps(r(ix),size(sec,1),radius);
            [col,wc] = taps(c(ix),size(sec,2),radius);
            values = zeros(numel(ix),1);
            for j = 1:size(col,2)
                indices = row+(col(:,j)-1)*size(sec,1);
                values = values+wc(:,j).*sum(wr.*double(reshape(sec(indices),size(row))),2);
            end
            aligned(ix) = values;
        end
    otherwise
        error('ipsart:Interpolation','Expected linear or sinc.');
end
end

function [idx,w] = taps(x,n,radius)
idx = floor(x(:))+(1-radius:radius);
d = x(:)-idx;
w = ones(size(d));
nz = d~=0;
w(nz) = sin(pi*d(nz))./(pi*d(nz));
w(nz & d==fix(d)) = 0;
w = w.*(0.5+0.5*cos(pi*d/radius));
w(idx<1 | idx>n) = 0;
idx = min(n,max(1,idx));
w = w./sum(w,2);
end
