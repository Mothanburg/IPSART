# Polarimetry

The [quick start](../README.md) runs all the following operations on synthetic data. Intensities and powers are linear. Each channel is a finite height × width single or double array. Supply co-registered channels in the same precision.

## Scattering and basis

Use the scattering-vector conventions of [Cloude and Pottier](https://doi.org/10.1109/36.551935). Form C = k kᴴ and T = U C Uᴴ for unitary U. The inverse uses Uᴴ T U. Both preserve span, the trace.

| Type | Lexicographic k | Pauli Uk, divided by √2 |
|---|---|---|
| 2 | HH, VV | HH + VV, HH − VV |
| 3 | HH, (HV + VH)/√2, VV | HH + VV, HH − VV, HV + VH |
| 4 | HH, HV, VH, VV | HH + VV, HH − VV, HV + VH, i(HV − VH) |

For three inputs to C3 or T3, VH equals HV. With four inputs to C3 the antisymmetric component is discarded. The C2 to T2 transform assumes co-polarized HH/VV. A C2 constructed from another pair must stay in its original channel basis. Specify the ordered channel names as in `ipsart.polsar.fromChannels('C2',vv,vh,{'VV','VH'})` or `ipsart.polsar.C2(a,{'VV','VH'})`. The default is HH,VV. Inspect `m.channels` after filtering or multilooking. Only that ordered default supports T2 or Cloude–Pottier.

```matlab
C = ipsart.polsar.fromChannels('C4',1,2i,3,4);
upper = C.component(1,4);
a = C.array();
copy = ipsart.polsar.C4(a);
T = copy.transform();
back = T.transform();
assert(norm(back.planes(:)-C.planes(:)) < 1e-12)
```

Array order is height × width × n × n, including singleton rows and columns. Constructors enforce Hermitian symmetry within 32 machine epsilons times the pixel maximum. They retain real diagonals and the upper triangle. Packed planes store the n diagonals followed by real/imaginary pairs in order 12, 13, …, 23, …. The lower triangle is conjugated. Use `C.withPlanes(x)` for a new value with replacement planes. Researchers supplying matrices are responsible for positive semidefiniteness.

## Multilook and Refined Lee

[Multilooking background](https://doi.org/10.1109/36.135814). Each complete block of R × C pixels yields its arithmetic mean, anchored at (1,1). Trailing remainders are discarded. An oversized block errors. Complex arrays are averaged coherently. For incoherent looks, first form outer products or intensities.

[Lee et al.](https://doi.org/10.1109/36.789635) motivate common span-driven filtering. In a replicated 7 × 7 window compare opposing 3 × 3 span means centered two steps from the pixel. Choose the largest absolute difference along row, column, main diagonal or other diagonal, in that tie order. Use the half-window whose mean is closest to the central subwindow, choosing the positive side on a tie. Include the center line, giving 28 samples. Accumulate in input precision with row index varying fastest. Differences within 32 machine epsilons times the largest absolute central or opposing sum are ties. Variance accumulation subtracts the center pixel before computing the first two moments.

```matlab
[direction,gradient] = ipsart.polsar.leeDirection(T.span());
[mu,V] = ipsart.polsar.leeStatistics(T.span(),direction);
gain = ipsart.polsar.leeWeight(mu,V,6);
local = ipsart.polsar.leeStatistics(T.planes,direction);
F = T.withPlanes(local+gain.*(T.planes-local));
```

Direction codes 1–4 correspond to positive row, column, main diagonal and negative-row positive-column. Add four for the reverse direction. Gradient is the absolute difference of the two 3 × 3 sums.

Let μ and V be the span mean and sample variance (denominator 27) there. For supplied positive integer looks L use b = max(0, (L − μ²/V)/(L + 1)), taking zero for V = 0. For every plane P return mean(P) + b(P − mean(P)) with the same direction and gain. This variant takes known looks and uses four absolute differences. It does not estimate the noise from the lowest-variance subwindows.

## H/α/A

[Cloude–Pottier](https://doi.org/10.1109/36.551935). Convert to T, sort eigenpairs by descending λ, normalize p = λ/Σλ and return H = −Σ p log(p)/log(n) over positive probabilities. Mean α = Σ pᵢ acos(|v₁ᵢ|) in degrees. Repeated eigenvalues make individual eigenvectors nonunique. A = (λ₂ − λ₃)/(λ₂ + λ₃) for n ≥ 3, using the first pair for n = 2. The four-channel output generalizes this statistic and ignores λ₄ in A. Zero denominators give zero. Eigenvalues below 64 epsilons of the spectral radius are treated as zero, with larger negative values rejected.

## Model powers

The three models take C3 or T3. Return surface, double bounce, volume, then helix where applicable. Power clipping is an implementation choice for incompatible mixtures. Inspect the inputs before interpreting saturated results.

- [Freeman–Durden](https://doi.org/10.1109/36.673687) uses random dipoles with volume V = min(span, 4C₂₂). Subtract 3V/8 from both co-pol powers to obtain a and b, and V/8 from C₁₃ to get z. The constrained term has power 2 max(0,ab − |z|²)/(a + b + 2|Re z|). Set it to zero for nonpositive residual diagonals or denominator. Positive Re z assigns this term to double bounce, otherwise to surface. The other term receives the residual.
- [Rotated Yamaguchi](https://doi.org/10.1109/TGRS.2010.2099124) uses the [extended volume](https://doi.org/10.1109/LGRS.2011.2162935) variant. Rotate coordinates 2 and 3 by half of atan2(2 Re T₂₃,T₂₂ − T₃₃), putting the larger diagonal first. Denote rotated diagonals by a,b,c, and off-diagonals 12 and 13 by p,q. Helix h = 2|Im T₂₃|, reset to zero if h > 2c. Select the dipole branch if a > b − h/2. Start correlation z = p.
- [G4U](https://doi.org/10.1109/TGRS.2012.2212446) uses the equivalent rotated correlation sum z = p + q and dipole criterion a − b + 7c/8 + h/16 > 0. See [algorithm diagram 3.37](https://backend.orbit.dtu.dk/ws/portalfiles/portal/246160289/Chapter_3.pdf#page=53).

For both four-component models classify (a + b − 2 Re p)/(a + b + 2 Re p) against ±2 dB using cross multiplication. Treat values within 16 machine epsilons times the larger co-pol power of a threshold as balanced. The balanced dipole case including the thresholds uses V = 2(2c − h). Outside that interval use V = 15(2c − h)/8 and adjust z by −V/6 below or +V/6 above. The non-dipole branch uses V = 15(2c − h)/16. Cap V at span − h. Let S = a − V/2 for dipoles and a otherwise, D = span − V − h − S. For dipoles with 2a + h > span use surface S + |z|²/S, otherwise S − |z|²/D. Skip corrections with nonpositive denominators, clamp surface to the remaining power, and assign the balance to double bounce.

## Experimental

`ipsart.experimental.classify(C,labels,'wishart')` iterates regularized class means from positive labels. The optional `'g0'` mode estimates inverse-gamma texture by moments. `tree = ipsart.experimental.PolBPT(C)` builds a four-neighbour Ward tree over matrix entries. `tree.prune(3)` retains three regions. This MATLAB reference rebuilds adjacency each merge and is intended for small patches. These experimental models and the transmit-specific `DualPolModelBased` have separate assumptions from the HH/VV Pauli basis.
