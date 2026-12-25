# Polarimetry Guide (`+polsar`, `+sar`, `+visualization`, `+experimental`, `+io`)

This guide walks through how to load your polarimetric SAR data into IPSART, run standard full-pol and dual-pol workflows, inspect or customize intermediate steps, and check exact mathematical definitions.

> **Key rule**: All polarimetric channels, intensities, and powers in IPSART are in **linear units** (not dB), using finite `single` or `double` floating-point arrays of matching `[height width]`.

---

## 1. Loading Your Data

Choose whichever format matches the data you already have:

### Case A: Complex SLC Channels in MATLAB (`HH`, `HV`, `VV` or `VV`, `VH`)

If you already loaded co-registered complex SLC matrices into MATLAB (for example from `.mat` or HDF5):

```matlab
% Full-pol (3 reciprocal channels: HH, HV, VV)
C3 = ipsart.polsar.fromChannels('C3', hh, hv, vv);

% Full-pol (4 channels: HH, HV, VH, VV) -> builds C4, or averages cross-pol into C3
C4 = ipsart.polsar.fromChannels('C4', hh, hv, vh, vv);
C3sym = ipsart.polsar.fromChannels('C3', hh, hv, vh, vv);

% Sentinel-1 / dual-pol (declare channel order explicitly!)
C2 = ipsart.polsar.fromChannels('C2', vv, vh, {'VV', 'VH'});
```

### Case B: ENVI Binary Files (`.bin` / `.img` + `.hdr`)

`ipsart.io.readEnvi` reads standard BSQ, BIL, and BIP ENVI rasters (both real and interleaved complex) and automatically locates the matching `.hdr` file:

```matlab
[hh, hdr, meta] = ipsart.io.readEnvi('scene_HH.bin');
hv = ipsart.io.readEnvi('scene_HV.bin');
vv = ipsart.io.readEnvi('scene_VV.bin');
C3 = ipsart.polsar.fromChannels('C3', hh, hv, vv);

% Save any 2D or 3D numeric result back to ENVI format
ipsart.io.writeEnvi('entropy.bin', H);
```

### Case C: PolSARpro `T3` Folder (or an Existing `H × W × 3 × 3` Matrix)

If you already exported a `T3` folder from PolSARpro (`T11.bin`, `T22.bin`, `T33.bin`, `T12_real.bin`, `T12_imag.bin`, ...), load the 9 real ENVI planes into an `H × W × 3 × 3` Hermitian array and wrap it in `ipsart.polsar.T3`:

```matlab
folder = 'path/to/T3';
rd = @(name) ipsart.io.readEnvi(fullfile(folder, name));

t11 = rd('T11.bin');  t22 = rd('T22.bin');  t33 = rd('T33.bin');
t12 = complex(rd('T12_real.bin'), rd('T12_imag.bin'));
t13 = complex(rd('T13_real.bin'), rd('T13_imag.bin'));
t23 = complex(rd('T23_real.bin'), rd('T23_imag.bin'));

[h, w] = size(t11);
A = zeros(h, w, 3, 3, class(t11));
A(:, :, 1, 1) = t11;  A(:, :, 2, 2) = t22;  A(:, :, 3, 3) = t33;
A(:, :, 1, 2) = t12;  A(:, :, 2, 1) = conj(t12);
A(:, :, 1, 3) = t13;  A(:, :, 3, 1) = conj(t13);
A(:, :, 2, 3) = t23;  A(:, :, 3, 2) = conj(t23);

T = ipsart.polsar.T3(A);
```

---

## 2. Step-by-Step Workflows

### Full-Pol Workflow (with Intermediate Inspection)

```matlab
% 1. Optional: estimate near-square multilook factors from pixel spacing (m) & incidence (deg)
[azLook, rgLook] = ipsart.sar.lookNumber(3.5, 4.7, 35);   % e.g. returns [2 1]

% 2. Multilook covariance C3, then convert to Pauli coherency T3
L = ipsart.sar.multilook(C3, [azLook rgLook]);
T = L.transform();

% 3. Inspect or crop a Matrix object anytime
sz   = T.imageSize();         % [height width]
span = T.span();              % total power T11 + T22 + T33
t12  = T.component(1, 2);     % complex HxW matrix element T12
sub  = T.crop(1:256, 1:256);  % spatial crop (returns a new T3)

% 4. Refined Lee filtering (looks = effective number of looks, e.g. azLook * rgLook)
F = ipsart.polsar.refinedLee(T, azLook * rgLook);

% 5. Decompositions
[H, alpha, A]       = ipsart.polsar.cloudePottier(F);
[Ps, Pd, Pv]        = ipsart.polsar.freemanDurden(F);
[PsY, PdY, PvY, PhY] = ipsart.polsar.yamaguchi(F);
[PsG, PdG, PvG, PhG] = ipsart.polsar.g4u(F);

% 6. Display Pauli RGB (use 'percentile' for real SAR images with bright point targets)
rgb = ipsart.visualization.pauliRGB(F, 'percentile');
imagesc(rgb); axis image off;
```

### Customizing Refined Lee Step by Step

If you are researching new edge detectors or speckle weight models, you can replace any stage of Refined Lee directly:

```matlab
[direction, gradient] = ipsart.polsar.leeDirection(T.span());
[mu, variance]        = ipsart.polsar.leeStatistics(T.span(), direction);
gain                  = ipsart.polsar.leeWeight(mu, variance, 6.5);   % accepts real ENL
localPlanes           = ipsart.polsar.leeStatistics(T.planes, direction);
F = T.withPlanes(localPlanes + gain .* (T.planes - localPlanes));
```

### Sentinel-1 Dual-Pol Workflow (`VV` / `VH`)

```matlab
C2 = ipsart.polsar.fromChannels('C2', vv, vh, {'VV', 'VH'});
C2 = ipsart.sar.multilook(C2, [4 1]);
F2 = ipsart.polsar.refinedLee(C2, 4);

% Eigenvalue H/alpha/A (runs directly in C2)
[H, alpha, A] = ipsart.polsar.cloudePottier(F2);

% Model-based dual-pol decomposition (Mascolo et al. 2022; 'V' for VV/VH, 'H' for HH/HV)
[ms, mv, alphaModel, delta] = ipsart.experimental.dualPolModelBased(F2, 'V');
```

> Note: co/cross dual-pol `C2` (`{'VV','VH'}` or `{'HH','HV'}`) intentionally rejects `transform()` to Pauli `T2`, because Pauli `T2` is only defined for co-pol `{'HH','VV'}`. Use `C2` directly in `multilook`, `refinedLee`, `cloudePottier`, and `dualPolModelBased`.

---

## 3. Function & Parameter Cheat Sheet

| Function | Typical Call | Notes & Parameter Guidance |
|---|---|---|
| `fromChannels` | `fromChannels('C3', hh, hv, vv)` | Supports `'C2'`–`'C4'`, `'T2'`–`'T4'`. For dual-pol co/cross pass `{'VV','VH'}` or `{'HH','HV'}`. |
| `Matrix` methods | `m.transform()`, `m.span()`, `m.component(i,j)` | Also `m.array()` (`H×W×n×n`), `m.imageSize()`, `m.crop(r,c)`, `m.castPrecision('single')`. |
| `lookNumber` | `[az, rg, res] = lookNumber(azSp, rgSp, incDeg, gridSize)` | Picks near-square integer looks; optional `gridSize` enforces a minimum ground resolution (m). |
| `multilook` | `multilook(x, [R C], backend, tile)` | Complete `R × C` block mean (trailing partial pixels discarded). Form `C`/`T` first for incoherent multilook. |
| `labelPooling` | `labelPooling(img, labels, @mean)` | Aggregates a 2D image over integer region labels `1..N` (e.g., superpixels). |
| `refinedLee` | `[F, stats] = refinedLee(m, looks, backend, tile)` | `looks` is positive real ENL (typically `R * C` after multilooking). Accelerated in C++. |
| `cloudePottier` | `[H, alpha, A] = cloudePottier(m, backend)` | `alpha` in degrees `[0, 90]`. Works on full-pol and dual-pol `C2`. Accelerated in C++. |
| `freemanDurden` | `[Ps, Pd, Pv] = freemanDurden(m)` | 3-component surface / double-bounce / volume powers (linear, sums to `span`). |
| `yamaguchi` | `[Ps, Pd, Pv, Ph] = yamaguchi(m, backend)` | Rotated 4-component model with extended volume. Accelerated in C++. |
| `g4u` | `[Ps, Pd, Pv, Ph] = g4u(m, backend)` | General 4-component unitary decomposition (Singh 2013). Accelerated in C++. |
| `pauliRGB` | `pauliRGB(m, 'percentile')` | Accepts `C3`/`T3`/`C4`/`T4`. `scale`: `'percentile'` (best for real SAR), `'log'`, or `'max'`. |
| `histStretch` | `histStretch(img, 'percentile', [2 98])` | Contrast stretch (`'none'`, `'linear'`, `'percentile'`, `'optimized linear'`, `'log'`), zero extra toolboxes. |
| `hist2d` | `[counts, xc, yc] = hist2d(x, y, ...)` | 2D joint histogram (e.g., $H$–$\alpha$ density plots) with optional heatmap display. |
| `dualPolModelBased` | `[ms, mv, alpha, delta] = dualPolModelBased(C2, 'V')` | Channel-order invariant (`{'VV','VH'}` or `{'VH','VV'}` for `'V'`; `'HH'`/`'HV'` for `'H'`). |
| `classify` | `labels = classify(m, initLabels, 'wishart', looks, iters)` | Iterative complex Wishart (`'wishart'`) or inverse-gamma texture (`'g0'`) classifier. |
| `PolBPT` | `tree = PolBPT(m); labels = tree.prune(k);` | 4-neighbor Ward binary partition tree (intended for small patches). |

---

## 4. Mathematical Definitions & References

### Scattering Vectors & Packed Hermitian Storage

Following [Cloude & Pottier (1997)](https://doi.org/10.1109/36.551935), IPSART forms the lexicographic covariance matrix $\mathbf{C} = \mathbf{k}\mathbf{k}^H$ and the unitary Pauli coherency matrix $\mathbf{T} = \mathbf{U}\mathbf{C}\mathbf{U}^H$ ($\mathbf{C} = \mathbf{U}^H\mathbf{T}\mathbf{U}$), preserving total power ($\mathrm{span} = \mathrm{tr}(\mathbf{C}) = \mathrm{tr}(\mathbf{T})$).

| Dim | Default `channels` | Lexicographic $\mathbf{k}$ | Pauli $\mathbf{U}\mathbf{k}$ (divided by $\sqrt{2}$) |
|---:|---|---|---|
| `2` | `{'HH', 'VV'}` | $[S_{HH},\; S_{VV}]^T$ | $[S_{HH}+S_{VV},\; S_{HH}-S_{VV}]^T$ |
| `3` | `{'HH', 'HV', 'VV'}` | $[S_{HH},\; \frac{S_{HV}+S_{VH}}{\sqrt{2}},\; S_{VV}]^T$ | $[S_{HH}+S_{VV},\; S_{HH}-S_{VV},\; S_{HV}+S_{VH}]^T$ |
| `4` | `{'HH', 'HV', 'VH', 'VV'}` | $[S_{HH},\; S_{HV},\; S_{VH},\; S_{VV}]^T$ | $[S_{HH}+S_{VV},\; S_{HH}-S_{VV},\; S_{HV}+S_{VH},\; i(S_{HV}-S_{VH})]^T$ |

Internally, `Matrix` objects store each Hermitian pixel as $n^2$ real planes (the $n$ real diagonals followed by `(real, imag)` pairs for upper-triangle entries `(1,2), (1,3), ..., (2,3), ...`). Constructors verify Hermitian symmetry within $32\varepsilon \max_{i,j}|A_{ij}|$, and `transform()` applies an exact $n^2 \times n^2$ linear map directly on the packed planes.

### Refined Lee Filter ([Lee et al. 1999](https://doi.org/10.1109/36.789635))

1. **Direction (`leeDirection`)**: in a replicated $7 \times 7$ span window, compare opposing $3 \times 3$ sums centered 2 pixels from center along 4 axes (row, column, main diagonal, anti-diagonal; codes `1..4`, plus `4` for the reverse side). Select the axis with maximum absolute gradient (breaking ties within $32\varepsilon \max(|\text{center}|, |\text{plus}|, |\text{minus}|)$ in axis order) and pick the 28-pixel half-window closest to the central $3 \times 3$ mean.
2. **Statistics (`leeStatistics`)**: 28-sample mean $\mu$ and sample variance $V$ (denominator 27, shifted by the center value and clamped at 0).
3. **MMSE weight (`leeWeight`)**: for positive finite real ENL $L$,
   $$b = \max\!\left(0,\; \frac{L - \mu^2 / V}{L + 1}\right) \quad (b = 0 \text{ when } V = 0).$$
4. **Update**: for every packed plane $P$, return $\bar{P} + b(P - \bar{P})$.

### Cloude–Pottier ($H/\alpha/A$, [Cloude & Pottier 1997](https://doi.org/10.1109/36.551935))

Full-pol (`C3`/`C4`) and `{'HH','VV'}` `C2` are transformed to Pauli `T`; co/cross `C2` is eigendecomposed directly in `C2`. Eigenvalues are sorted descending ($\lambda_1 \ge \dots \ge \lambda_n$); values below $64\varepsilon \max|\lambda|$ are zeroed and larger negative eigenvalues raise `ipsart:PSD`. With $p_i = \lambda_i / \sum_j \lambda_j$:

$$H = -\frac{1}{\ln n} \sum_{p_i > 0} p_i \ln p_i, \qquad \bar{\alpha} = \sum_i p_i \arccos(|v_{1i}|)\;\text{(deg)}, \qquad A = \frac{\lambda_j - \lambda_{j+1}}{\lambda_j + \lambda_{j+1}}$$

where $j = 2$ for $n \ge 3$ and $j = 1$ for $n = 2$ (zero denominator returns `0`).

### Model-Based Decompositions

- **Freeman–Durden** ([Freeman & Durden 1998](https://doi.org/10.1109/36.673687)): random dipole volume $P_v = \min(\mathrm{span}, 4 C_{22})$; residual co-pol terms $a = C_{11} - \frac{3}{8}P_v$, $b = C_{33} - \frac{3}{8}P_v$, $z = C_{13} - \frac{1}{8}P_v$; constrained term $2\max(0, ab - |z|^2)/(a + b + 2|\mathrm{Re}\,z|)$ assigned to $P_d$ if $\mathrm{Re}\,z > 0$, else $P_s$.
- **Yamaguchi & G4U** ([Yamaguchi et al. 2011](https://doi.org/10.1109/TGRS.2010.2099124); [Sato et al. 2012](https://doi.org/10.1109/LGRS.2011.2162935); [Singh et al. 2013](https://doi.org/10.1109/TGRS.2012.2212446); [Lopez-Sanchez et al. 2021, Fig. 3.37](https://backend.orbit.dtu.dk/ws/portalfiles/portal/246160289/Chapter_3.pdf#page=53)): Jacobi rotation of the $(2,3)$ block by $\frac{1}{2}\mathrm{atan2}(2\,\mathrm{Re}\,T_{23}, T_{22} - T_{33})$, helix power $P_h = 2|\mathrm{Im}\,T_{23}|$ (zeroed if $P_h > 2c$), co-pol ratio tested against $\pm 2\text{ dB}$ ($16\varepsilon$ tie tolerance). Yamaguchi uses $z = p$ and dipole condition $a > b - P_h/2$; G4U uses $z = p + q$ and $a - b + \frac{7}{8}c + \frac{1}{16}P_h > 0$.
- **Dual-Pol Model-Based** ([Mascolo et al. 2022](https://doi.org/10.1109/TGRS.2021.3137588)): solves $0.75\,m_v^2 + (-2s_1 + s_2)\,m_v + (s_1^2 - s_2^2 - s_3^2 - s_4^2) = 0$ in the co/cross Stokes frame so $\alpha = 0^\circ$ is pure co-pol and $\alpha = 90^\circ$ is pure cross-pol.
- **Classification & Multilook References**: [Moreira (1991)](https://doi.org/10.1109/36.135814); [Lee et al. (1999)](https://doi.org/10.1109/36.789621); [Nascimento et al. (2023)](https://doi.org/10.1007/s11222-023-10298-0).
