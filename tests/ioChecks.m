function ioChecks()
for data = {uint16(reshape(1:12,2,3,2)),single(1i*rand(1,7,2)),rand(5)+1i*rand(5)}
    file = tempname;
    ipsart.io.writeEnvi(file,data{1});
    cleanup = onCleanup(@() deletePair(file));
    y = ipsart.io.readEnvi(file);
    assert(isequal(data{1},y) && strcmp(class(y),class(data{1})));
    clear cleanup
end
end
