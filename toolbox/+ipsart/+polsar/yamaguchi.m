function [surface,dbl,volume,helix] = yamaguchi(m)
% Rotated four-component model with extended volume scattering.
[surface,dbl,volume,helix] = ipsart.internal.fourPower(m,false);
end
