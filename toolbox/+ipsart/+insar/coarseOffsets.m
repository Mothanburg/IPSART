function [shift,quality,scores] = coarseOffsets(ref,sec,points,radius,search)
% Normalized amplitude correlation. Positive shift samples later in secondary.
ipsart.internal.image(ref);
ipsart.internal.image(sec);
validateattributes(points,{'numeric'},{'ncols',2,'integer','finite','positive'});
validateattributes(radius,{'numeric'},{'scalar','integer','positive','finite'});
validateattributes(search,{'numeric'},{'scalar','integer','positive','finite'});
n = size(points,1);
shift = nan(n,2);
quality = nan(n,1);
scores = nan(2*search+1,2*search+1,n);
box = ones(2*radius+1);
for k = 1:n
    r = points(k,1);
    c = points(k,2);
    a = -radius:radius;
    b = -radius-search:radius+search;
    if r+b(1)<1 || c+b(1)<1 || r+b(end)>size(sec,1) || c+b(end)>size(sec,2) ...
            || r+radius>size(ref,1) || c+radius>size(ref,2), continue; end
    target = double(abs(ref(r+a,c+a)));
    target = target-mean(target(:));
    region = double(abs(sec(r+b,c+b)));
    region = region-mean(region(:));
    energy = conv2(region.^2,box,'valid')-conv2(region,box,'valid').^2/numel(box);
    den = norm(target,'fro')*sqrt(max(0,energy));
    score = conv2(region,rot90(target,2),'valid')./den;
    score(den==0) = -inf;
    [peak,idx] = max(score(:));
    if ~isfinite(peak), continue; end
    [i,j] = ind2sub(size(score),idx);
    shift(k,:) = [i j]-search-1;
    quality(k) = peak;
    scores(:,:,k) = score;
end
end
