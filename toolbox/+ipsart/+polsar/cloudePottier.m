function [H,alpha,A] = cloudePottier(m)
% Entropy, mean alpha in degrees and anisotropy in the Pauli basis.
if m.basis=='C', m = m.transform(); end
n = m.dim;
x = reshape(m.array(),[],n,n);
[h,w,~] = size(m.planes);
H = zeros(h,w,class(x));
alpha = H;
A = H;
for k = 1:h*w
    [v,d] = eig(reshape(x(k,:,:),n,n));
    [lambda,order] = sort(real(diag(d)),'descend');
    tol = 64*eps(class(x))*max(abs(lambda));
    if lambda(end)<-tol
        error('ipsart:PSD','Negative eigenvalue at pixel %d.',k);
    end
    lambda(lambda<tol) = 0;
    if lambda(1)==0, continue; end
    p = lambda/sum(lambda);
    nz = p(p>0);
    H(k) = -sum(nz.*log(nz))/log(n);
    alpha(k) = acosd(min(1,abs(v(1,order))))*p;
    j = min(2,n-1);
    if lambda(j)>0
        A(k) = (lambda(j)-lambda(j+1))/(lambda(j)+lambda(j+1));
    end
end
end
