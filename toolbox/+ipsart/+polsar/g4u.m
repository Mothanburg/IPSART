function [surface,dbl,volume,helix] = g4u(m)
% General four-component decomposition with unitary transformation.
[surface,dbl,volume,helix] = ipsart.internal.fourPower(m,true);
end
