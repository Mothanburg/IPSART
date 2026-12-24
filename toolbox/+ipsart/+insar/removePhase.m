function out = removePhase(z,phase)
% Subtract an unwrapped or wrapped phase in radians.
assert(isreal(phase) && (isscalar(phase) || isequal(size(z),size(phase))),'Invalid phase.');
out = z.*exp(-1i*phase);
end
