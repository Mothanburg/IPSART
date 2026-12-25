function ioChecks()
    for data = {uint16(reshape(1:12, 2, 3, 2)), single(1i * rand(1, 7, 2)), rand(5) + 1i * rand(5)}
        file = tempname;
        ipsart.io.writeEnvi(file, data{1}, struct('description', '{IPSART test}'));
        cleanup = onCleanup(@() deletePair(file));
        [y, hdr, meta] = ipsart.io.readEnvi(file);
        assert(isequal(data{1}, y) && strcmp(class(y), class(data{1})));
        assert(~isempty(strfind(hdr, 'description = {IPSART test}')));
        assert(meta.lines == size(data{1}, 1) && meta.samples == size(data{1}, 2) && ...
               meta.bands == size(data{1}, 3) && meta.complex == (~isreal(data{1})));
        clear cleanup;
    end
    % Header omitting optional header offset and byte order defaults to 0 / little-endian.
    file = tempname;
    raw = single([1 2 3; 4 5 6]);
    ipsart.io.writeEnvi(file, raw);
    cleanup = onCleanup(@() deletePair(file));
    f = fopen([file '.hdr'], 'wt');
    fprintf(f, 'ENVI\nsamples = 3\nlines = 2\nbands = 1\ninterleave = bsq\ndata type = 4\n');
    fclose(f);
    [y, ~, meta] = ipsart.io.readEnvi(file);
    assert(isequal(y, raw) && meta.headerOffset == 0 && meta.byteOrder == 0);
end
