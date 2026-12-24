function A = phaseDesign(model,time,range)
validateattributes(time,{'double'},{'real','finite','nonempty'});
validateattributes(range,{'double'},{'real','finite','size',size(time)});
t = (time(:)-model.center(1))/model.scale(1);
r = (range(:)-model.center(2))/model.scale(2);
A = ones(numel(t),21);
k = 1;
for degree = 1:5
    for j = 0:degree
        k = k+1;
        A(:,k) = t.^(degree-j).*r.^j;
    end
end
end
