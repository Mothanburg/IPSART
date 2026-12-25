# Polarimetry (`+polsar`, `+sar`, `+visualization`, `+experimental`)

IPSART represents polarimetric covariance and coherency matrices as immutable value objects so every intermediate stage—multilooking, basis transformation, speckle filtering, or decomposition—can be inspected directly.

All intensities and powers are in **linear units**. Supply co-registered, finite `height × width` channels in the same floating-point precision (`single` or `double`).

## Scattering Vectors & Matrix Objects

Following [Cloude & Pottier (1997)](https://doi.org/10.1109/36.551935), IPSART forms the lexicographic covariance matrix $\mathbf{C} = \mathbf{k}\mathbf{k}^H$ and the unitary Pauli coherency matrix $\mathbf{T} = \mathbf{U}\mathbf{C}\mathbf{U}^H$ (with inverse $\mathbf{C} = \mathbf{U}^H \mathbf{T} \mathbf{U}$). Both preserve total power ($\mathrm{span} = \mathrm{tr}(\mathbf{C}) = \mathrm{tr}(\mathbf{T})$).

| Dim | Default `channels` | Lexicographic $\mathbf{k}$ | Pauli $\mathbf{U}\mathbf{k}$ (divided by $\sqrt{2}$) |
|---:|---|---|---|
| `2` | `{'HH', 'VV'}` | $[S_{HH},\; S_{VV}]^T$ | $[S_{HH}+S_{VV},\; S_{HH}-S_{VV}]^T$ |
| `3` | `{'HH', 'HV', 'VV'}` | $[S_{HH},\; \frac{S_{HV}+S_{VH}}{\sqrt{2}},\; S_{VV}]^T$ | $[S_{HH}+S_{VV},\; S_{HH}-S_{VV},\; S_{HV}+S_{VH}]^T$ |
| `4` | `{'HH', 'HV', 'VH', 'VV'}` | $[S_{HH},\; S_{HV},\; S_{VH},\; S_{VV}]^T$ | $[S_{HH}+S_{VV},\; S_{HH}-S_{VV},\; S_{HV}+S_{VH},\; i(S_{HV}-S_{VH})]^T$ |

- Passing 3 channels to `C3`/`T3` assumes reciprocity ($S_{VH} = S_{HV}$). Passing 4 channels to `C3`/`T3` averages the cross-pol channels symmetrically and discards the antisymmetric component.
- For co/cross dual-pol sensors such as Sentinel-1, specify ordered channel names explicitly: `ipsart.polsar.fromChannels('C2', vv, vh, {'VV', 'VH'})`. Non-`{'HH', 'VV'}` `C2` objects intentionally reject `transform()` to Pauli `T2`, while remaining directly usable in `multilook`, `refinedLee`, `cloudePottier`, and `dualPolModelBased`.

### Packed Storage & Helper Methods

`Matrix` subclasses (`C2`–`C4`, `T2`–`T4`) pack each Hermitian pixel into $n^2$ real planes: the $n$ real diagonals followed by `(real, imag)` pairs for upper-triangle entries `(1,2), (1,3), ..., (2,3), ...`.

- Constructors enforce Hermitian symmetry within $32\varepsilon \max_{i,j}|A_{ij}|$ per pixel (callers supplying raw matrices remain responsible for positive semidefiniteness).
- `transform()` acts directly on the packed real planes via an exact $n^2 \times n^2$ linear map without expanding a full 4D complex array.
- Useful methods: `m.component(i, j)`, `m.array()` (`height × width × n × n`), `m.span()`, `m.imageSize()`, `m.crop(rows, cols)`, `m.castPrecision('single' | 'double')`, and `m.withPlanes(x)`.

```matlab
C = ipsart.polsar.fromChannels('C4', 1, 2i, 3, 4);
T = C.transform();
back = T.transform();
assert(norm(back.planes(:) - C.planes(:)) < 1e-12);
```

## Multilook, Look Estimation & Region Pooling

- **`ipsart.sar.multilook(x, [R C], backend, tile)`**: arithmetic block mean over complete `R × C` blocks anchored at `(1, 1)` ([Moreira 1991](https://doi.org/10.1109/36.135814)). Trailing partial blocks are discarded. Complex arrays are averaged coherently; form `Matrix` outer products first for incoherent multilooking.
- **`[az, rg, res] = ipsart.sar.lookNumber(azSpacing, rgSpacing, incDeg, gridSize)`**: chooses near-square integer look factors that optionally meet a minimum ground grid spacing `gridSize`.
- **`ipsart.sar.labelPooling(image, labels, @mean)`**: aggregates a 2D raster over contiguous integer region labels `1..N`.

## Refined Lee Filtering

Following [Lee et al. (1999)](https://doi.org/10.1109/36.789635), IPSART drives filtering across all matrix planes using a common directional window and MMSE gain derived from the total span:

1. **Direction selection (`leeDirection`)**: in a replicated $7 \times 7$ neighborhood, compare opposing $3 \times 3$ span sums centered two pixels from the center along 4 axes (row, column, main diagonal, anti-diagonal; codes `1..4`, plus `4` for the reverse side). Pick the axis with the largest absolute gradient (breaking ties within $32\varepsilon \max(|\text{center}|, |\text{plus}|, |\text{minus}|)$ in axis order) and keep the 28-pixel half-window closest to the central $3 \times 3$ mean.
2. **Local statistics (`leeStatistics`)**: compute the 28-sample mean $\mu$ and sample variance $V$ (denominator 27, shifted by the center pixel for numerical stability and clamped at 0).
3. **MMSE weight (`leeWeight`)**: for any positive finite real equivalent number of looks $L$,
   $$b = \max\!\left(0,\; \frac{L - \mu^2 / V}{L + 1}\right) \quad (b = 0 \text{ when } V = 0).$$
4. **Apply**: for every packed plane $P$, return $\bar{P} + b(P - \bar{P})$.

Every intermediate step is exposed so researchers can swap direction estimators or weight models:

```matlab
[direction, gradient] = ipsart.polsar.leeDirection(T.span());
[mu, variance] = ipsart.polsar.leeStatistics(T.span(), direction);
gain = ipsart.polsar.leeWeight(mu, variance, 6.5);
local = ipsart.polsar.leeStatistics(T.planes, direction);
F = T.withPlanes(local + gain .* (T.planes - local));
```

## Cloude–Pottier ($H/\alpha/A$)

`[H, alpha, A] = ipsart.polsar.cloudePottier(m, backend)` computes the eigenvalue decomposition of the coherency matrix ([Cloude & Pottier 1997](https://doi.org/10.1109/36.551935)):

- Full-pol (`C3`/`C4`) and `{'HH', 'VV'}` `C2` are transformed to Pauli `T`. Co/cross dual-pol `C2` (`{'VV', 'VH'}`, `{'HH', 'HV'}`) is eigendecomposed directly in `C2`, measuring $\alpha$ relative to the first channel.
- Eigenvalues are sorted descending ($\lambda_1 \ge \dots \ge \lambda_n$). Values below $64\varepsilon \max|\lambda|$ are zeroed; larger negative eigenvalues raise an `ipsart:PSD` error.
- With probabilities $p_i = \lambda_i / \sum_j \lambda_j$:
  $$H = -\frac{1}{\ln n} \sum_{p_i > 0} p_i \ln p_i, \qquad \bar{\alpha} = \sum_i p_i \arccos(|v_{1i}|)\;\text{(deg)}, \qquad A = \frac{\lambda_j - \lambda_{j+1}}{\lambda_j + \lambda_{j+1}}$$
  where $j = 2$ for $n \ge 3$ (ignoring $\lambda_4$ in $A$) and $j = 1$ for $n = 2$. Zero denominators return `0`.

## Model-Based Power Decompositions

All three full-pol models accept `C3` or `T3` and return linear scattering powers summing to $\mathrm{span}$:

| Function | Outputs | Reference & Model Notes |
|---|---|---|
| `freemanDurden(m)` | `Ps, Pd, Pv` | [Freeman & Durden (1998)](https://doi.org/10.1109/36.673687). Random dipole volume $P_v = \min(\mathrm{span}, 4 C_{22})$; residual co-pol terms $a = C_{11} - \frac{3}{8}P_v$, $b = C_{33} - \frac{3}{8}P_v$, $z = C_{13} - \frac{1}{8}P_v$; constrained term $2\max(0, ab - |z|^2)/(a + b + 2|\mathrm{Re}\,z|)$ assigned to $P_d$ if $\mathrm{Re}\,z > 0$, else $P_s$. |
| `yamaguchi(m, backend)` | `Ps, Pd, Pv, Ph` | Rotated 4-component model ([Yamaguchi et al. 2011](https://doi.org/10.1109/TGRS.2010.2099124)) with extended volume ([Sato et al. 2012](https://doi.org/10.1109/LGRS.2011.2162935)). Jacobi-rotates the $(2,3)$ block by $\frac{1}{2}\mathrm{atan2}(2\,\mathrm{Re}\,T_{23}, T_{22} - T_{33})$ (larger diagonal first), sets $P_h = 2|\mathrm{Im}\,T_{23}|$ (reset to $0$ if $P_h > 2c$), selects dipole branch when $a > b - P_h/2$, and uses correlation $z = p$. |
| `g4u(m, backend)` | `Ps, Pd, Pv, Ph` | General 4-component unitary model ([Singh et al. 2013](https://doi.org/10.1109/TGRS.2012.2212446); [Fig. 3.37](https://backend.orbit.dtu.dk/ws/portalfiles/portal/246160289/Chapter_3.pdf#page=53)). Uses rotated correlation sum $z = p + q$ and dipole criterion $a - b + \frac{7}{8}c + \frac{1}{16}P_h > 0$. |

In both four-component models, the co-pol ratio $(a + b - 2\,\mathrm{Re}\,p)/(a + b + 2\,\mathrm{Re}\,p)$ is tested against $\pm 2\text{ dB}$ via cross multiplication (with $16\varepsilon$ tie tolerance). Volume power is $2(2c - P_h)$ in the balanced dipole case, $\frac{15}{8}(2c - P_h)$ outside $\pm 2\text{ dB}$ (adjusting $z$ by $\mp P_v/6$), and $\frac{15}{16}(2c - P_h)$ on the non-dipole branch, capped at $\mathrm{span} - P_h$. Surface and double-bounce powers are clamped to $[0, \mathrm{span} - P_h - P_v]$.

## Visualization & Experimental Primitives

- **`ipsart.visualization.pauliRGB(m, scale)`**: double-bounce / cross-pol / surface RGB from `C3`, `T3`, `C4`, or `T4`. `scale` accepts `'max'` (common peak), `'percentile'` (2–98% per channel, recommended for real SAR scenes), or `'log'`.
- **`ipsart.visualization.histStretch(bands, method, ...)`**: Base-MATLAB contrast stretching (`'none'`, `'linear'`, `'percentile'`, `'optimized linear'`, `'log'`) with no Statistics Toolbox dependency.
- **`[counts, xc, yc] = ipsart.visualization.hist2d(x, y, ...)`**: 2D density histogram with optional heatmap plotting and safe out-of-range filtering.
- **`ipsart.experimental.classify(m, labels, method, looks, iterations)`**: iterative complex Wishart (`'wishart'`) or inverse-gamma texture (`'g0'`) classification ([Lee et al. 1999](https://doi.org/10.1109/36.789621); [Nascimento et al. 2023](https://doi.org/10.1007/s11222-023-10298-0)).
- **`ipsart.experimental.PolBPT(m)`**: four-neighbor Ward binary partition tree over matrix entries (`tree.prune(k)` extracts `k` regions; intended for small patches).
- **`[ms, mv, alpha, delta] = ipsart.experimental.dualPolModelBased(C2, polTx)`**: dual-pol model-based decomposition ([Mascolo et al. 2022](https://doi.org/10.1109/TGRS.2021.3137588)). Validates `C2.channels` against `'H'` (`HH`/`HV`) or `'V'` (`VV`/`VH`) independently of channel order, and solves
  $$0.75\,m_v^2 + (-2 s_1 + s_2)\,m_v + (s_1^2 - s_2^2 - s_3^2 - s_4^2) = 0$$
  in the co/cross Stokes frame so $\alpha = 0^\circ$ is pure co-pol and $\alpha = 90^\circ$ is pure cross-pol.
