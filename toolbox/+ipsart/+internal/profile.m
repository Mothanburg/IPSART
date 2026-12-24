function backend = profile(key,times,errors,tolerance)
% Session-local decisions. Times and errors are ordered MATLAB, CPU, Vulkan.
persistent keys choices
if isempty(keys), keys = {}; choices = {}; end
idx = find(strcmp(key,keys),1);
if nargin>1
    if isempty(idx), idx = numel(keys)+1; end
    times(~isfinite(errors) | errors>tolerance | times<=0 | ~isfinite(times)) = inf;
    [best,pick] = min(times(1:2));
    assert(isfinite(best),'No valid CPU baseline.');
    if times(3)<=best/1.5, pick = 3; end
    names = {'matlab','cpu','vulkan'};
    keys{idx} = key;
    choices{idx} = names{pick};
end
backend = 'matlab';
if ~isempty(idx), backend = choices{idx}; end
end
