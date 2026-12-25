function z = interferogram(ref, sec)
    assert(isequal(size(ref), size(sec)) && ismatrix(ref) && isfloat(ref) && isfloat(sec), ...
           'Expected matching floating-point SLC matrices.');
    z = ref .* conj(sec);
end
