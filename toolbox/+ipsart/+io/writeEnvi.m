function writeEnvi(path,data)
% Little-endian BSQ. Header name appends .hdr to the complete path.
path = char(path);
assert(~isempty(data) && ndims(data)<=3 && ~issparse(data),'Expected a dense raster.');
classes = {'uint8','int16','int32','single','double','uint16','uint32','int64','uint64'};
types = [1 2 3 4 5 12 13 14 15];
type = types(strcmp(class(data),classes));
assert(~isempty(type),'Unsupported data type.');
[h,w,p] = size(data);
raw = permute(data,[2 1 3]);
if ~isreal(raw)
    assert(isfloat(raw),'Expected floating point complex samples.');
    type = 6+3*isa(raw,'double');
    raw = [real(raw(:)).'; imag(raw(:)).'];
end
f = fopen(path,'wb','ieee-le');
assert(f>=0,'Cannot open raster.');
cleanup = onCleanup(@() fclose(f));
assert(fwrite(f,raw,class(raw))==numel(raw),'Incomplete ENVI raster write.');
clear cleanup
f = fopen([path '.hdr'],'wt');
assert(f>=0,'Cannot open header.');
cleanup = onCleanup(@() fclose(f));
fprintf(f,'ENVI\nsamples = %d\nlines = %d\nbands = %d\n',w,h,p);
fprintf(f,'header offset = 0\nbyte order = 0\ninterleave = bsq\ndata type = %d\n',type);
end
