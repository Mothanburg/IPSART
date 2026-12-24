function matrixChecks()
for n = 2:4
    args = cell(1,n);
    for k = 1:n
        args{k} = randn(1,7)+1i*randn(1,7);
    end
    c = ipsart.polsar.fromChannels(['C' num2str(n)],args{:});
    t = c.transform();
    back = t.transform();
    closeTo(c.array(),back.array(),2e-14);
    closeTo(c.span(),t.span(),2e-14);
    closeTo(c.component(n,1),conj(c.component(1,n)),0);
    assert(isequal(size(c.array()),[1 7 n n]));
    [H,~,A] = ipsart.polsar.cloudePottier(t);
    closeTo(H,zeros(1,7),1e-12);
    assert(all(isfinite(A)));
end
x = ipsart.polsar.fromChannels('T4',1,2i,3,4);
v = [5;-3;2i+3;1i*(2i-3)]/sqrt(2);
closeTo(reshape(x.array(),4,4),v*v',1e-14);
x = ipsart.polsar.fromChannels('T3',1,2i,3,4);
closeTo(reshape(x.array(),3,3),v(1:3)*v(1:3)',1e-14);
x = ipsart.polsar.fromChannels('T2',1,1i);
closeTo(x.component(1,2),1i,1e-14);
fails(@() ipsart.polsar.C2(reshape([1 1i;1i 1],1,1,2,2)));
fails(@() ipsart.polsar.cloudePottier(diagonal([1 0 -1])));
[H,alpha,A] = ipsart.polsar.cloudePottier(diagonal([1 1 0]));
closeTo([H alpha A],[log(2)/log(3) 45 1],1e-12);
[H,alpha,A] = ipsart.polsar.cloudePottier(diagonal([0 0 0]));
closeTo([H alpha A],[0 0 0],0);
dual = ipsart.polsar.fromChannels('C2',ones(5),1i*ones(5),{'VV','VH'});
look = ipsart.sar.multilook(dual,[2 2]);
filtered = ipsart.polsar.refinedLee(look,4);
assert(isequal(filtered.channels,{'VV','VH'}));
fails(@() dual.transform());
fails(@() ipsart.polsar.cloudePottier(dual));
fails(@() ipsart.polsar.fromChannels('T2',1,2,{'HH','HV'}));
fails(@() ipsart.polsar.fromChannels('C2',1,2,{'HH','HH'}));
end
