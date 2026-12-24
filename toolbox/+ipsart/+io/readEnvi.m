function [data,header] = readEnvi(path,headerPath)
% ENVI standard raster, real or interleaved complex samples.
path = char(path);
if nargin<2
    headerPath = [path '.hdr'];
    if ~isfile(headerPath)
        [folder,name] = fileparts(path);
        headerPath = fullfile(folder,[name '.hdr']);
    end
end
header = fileread(headerPath);
assert(strncmpi(strtrim(header),'ENVI',4),'Missing ENVI signature.');
h = number(header,'lines');
w = number(header,'samples');
p = number(header,'bands');
offset = number(header,'header offset');
order = number(header,'byte order');
type = number(header,'data type');
assert(all([h w p]>0) && order<=1,'Invalid ENVI dimensions or byte order.');
names = {'uint8','int16','int32','single','double','single','','','double',...
    '','','uint16','uint32','int64','uint64'};
assert(type>0 && type<=numel(names) && ~isempty(names{type}),'Unknown ENVI sample type.');
switch lower(field(header,'interleave'))
    case 'bsq', axes = [2 1 3];
    case 'bil', axes = [2 3 1];
    case 'bip', axes = [3 2 1];
    otherwise, error('ipsart:ENVI','Unknown interleave.');
end
formats = {'ieee-le','ieee-be'};
f = fopen(path,'rb',formats{order+1});
assert(f>=0,'Cannot open raster.');
cleanup = onCleanup(@() fclose(f));
assert(fseek(f,offset,'bof')==0,'Invalid header offset.');
paired = type==6 || type==9;
count = h*w*p*(1+paired);
raw = fread(f,count,['*' names{type}]);
assert(numel(raw)==count,'Truncated ENVI raster.');
if paired, raw = complex(raw(1:2:end),raw(2:2:end)); end
sz = [h w p];
data = ipermute(reshape(raw,sz(axes)),axes);
end

function token = field(header,name)
parts = regexpi(header,['(?m)^[ \t]*' name '[ \t]*=[ \t]*([^\s;]+)'],'tokens','once');
assert(~isempty(parts),'Missing ENVI field %s.',name);
token = parts{1};
end

function value = number(header,name)
value = str2double(field(header,name));
validateattributes(value,{'double'},{'integer','nonnegative','finite','scalar'});
end
