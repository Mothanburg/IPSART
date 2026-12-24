function out = lee(x,n,looks)
% Compare opposing 3x3 subwindows, then select the side closest to center.
[h,w,p] = size(x);
rows = max(1,min(h,-2:h+3));
cols = max(1,min(w,-2:w+3));
span = sum(x(:,:,1:n),3);
a = span(rows,cols);
box = conv2(a,ones(3,class(a)),'valid');
center = box(3:h+2,3:w+2);
% Break gradient ties in favour of straight edges before diagonals.
axes = [1 0; 0 1; 1 1; -1 1];
best = -ones(h,w,class(a));
direction = zeros(h,w);
for k = 1:4
    dy = axes(k,1);
    dx = axes(k,2);
    plus = box((3:h+2)+2*dy,(3:w+2)+2*dx);
    minus = box((3:h+2)-2*dy,(3:w+2)-2*dx);
    gradient = abs(plus-minus);
    take = gradient>best;
    best(take) = gradient(take);
    side = abs(plus-center)>abs(minus-center);
    direction(take) = k+4*side(take);
end
[dy,dx] = ndgrid(-3:3);
out = zeros(size(x),class(x));
for k = 1:8
    mask = direction==k;
    if ~any(mask(:)), continue; end
    axis = axes(mod(k-1,4)+1,:);
    % conv2 reverses the kernel.
    kernel = cast((dy*axis(1)+dx*axis(2))*sign(4.5-k)<=0,class(a));
    mu = conv2(a,kernel,'valid')/28;
    ss = conv2(a.^2,kernel,'valid');
    variance = max(0,(ss(mask)-28*mu(mask).^2)/27);
    gain = zeros(size(variance),class(a));
    ok = variance>0;
    avg = mu(mask);
    gain(ok) = max(0,(looks-avg(ok).^2./variance(ok))/(looks+1));
    for j = 1:p
        page = x(:,:,j);
        local = conv2(page(rows,cols),kernel,'valid')/28;
        result = out(:,:,j);
        result(mask) = local(mask)+gain.*(page(mask)-local(mask));
        out(:,:,j) = result;
    end
end
end
