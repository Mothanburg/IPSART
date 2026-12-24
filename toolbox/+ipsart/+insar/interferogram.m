function z = interferogram(ref,sec)
assert(isequal(size(ref),size(sec)) && ismatrix(ref),'SLC shapes must match.');
z = ref.*conj(sec);
end
