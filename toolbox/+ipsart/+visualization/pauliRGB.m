function rgb = pauliRGB(m)
% Pauli power RGB (double bounce, cross-pol, surface) with common scaling.
assert(m.dim==3,'Expected C3 or T3.');
if m.basis=='C', m = m.transform(); end
rgb = sqrt(max(0,m.planes(:,:,[2 3 1])));
peak = max(rgb(:));
if peak>0, rgb = rgb/peak; end
end
