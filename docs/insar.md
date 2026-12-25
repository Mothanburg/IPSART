# Interferometry & Orbit Geometry (`+insar`, `+geometry`)

IPSART exposes every registration, resampling, orbit interpolation, geolocation, baseline, and phase-flattening step as an independent function so researchers can test alternative offset models, orbit interpolators, or filters without rebuilding a pipeline.

**Conventions**:
- Image coordinates are **1-based `[row col]`**.
- Displacements $(\Delta r, \Delta c)$ point **from reference to secondary** in pixels: the aligned secondary is sampled at $(r + \Delta r,\; c + \Delta c)$.
- Orbits and ground coordinates use **ECEF double precision** in metres, m/s, and seconds relative to a declared epoch.

## Registration, Pre-Stacking & Resampling

```matlab
rng(1);
ref = randn(100) + 1i * randn(100);
sec = circshift(ref, [2 -3]) * exp(-0.6i);

p = ipsart.insar.controlPoints(ref, 16, 16);
[d, q, score] = ipsart.insar.coarseOffsets(ref, sec, p, 8, 6);
[fine, peak] = ipsart.insar.dftOffsets(ref, sec, p, d, 8);
keep = ipsart.insar.inliers(fine, q);
model = ipsart.insar.fitOffsets(p(keep, :), fine(keep, :), 1);

aligned = ipsart.insar.resample(sec, model, size(ref), 'sinc');
z = ipsart.insar.interferogram(ref, aligned);
flat = ipsart.insar.removePhase(z, 0.6);
gamma = ipsart.insar.coherence(ref, aligned, [7 7], 0.6);
filtered = ipsart.insar.goldstein(flat, 0.5, 32, 3);
```

| Function | Role & Key Details |
|---|---|
| `stackCreating(ref, refPt, sec1, secPt1, ...)` | Pre-stacks multiple SLCs by integer tie-point offsets onto their exact common overlap (analogous to ESA SNAP Stack Creating). Returns structs with `image`, `rowSkip`, and `colSkip`. |
| `controlPoints(slc, spacing, margin)` | Selects regular grid centers with non-constant $3 \times 3$ amplitude. Choose `margin >= radius + search`. |
| `coarseOffsets(ref, sec, pts, radius, search)` | Normalized mean-removed amplitude correlation. Both `radius` and `search` accept either a scalar or `[rRow rCol]` rectangular pair. Returns integer shifts, peak quality, and the full score cube. |
| `fineOffsets(coarse, scores)` | Separable 3-point parabolic refinement $(l - r) / (2(l - 2m + r))$ around interior amplitude peaks. |
| `dftOffsets(ref, sec, pts, coarse, radius, upsample)` | Coherent complex subpixel refinement ([Guizar-Sicairos et al. 2008](https://doi.org/10.1364/OL.33.000156)): applies a separable Hann taper and evaluates the inverse cross-spectrum on a $\pm 1\text{ px}$ neighborhood (default `upsample = 50`). |
| `inliers(shifts, quality, minScore, scale)` | Rejects non-finite matches, scores below `minScore` (default `0.3`), and componentwise MAD outliers beyond $\max(0.25,\; \text{scale} \cdot 1.4826\,\mathrm{MAD})$. |
| `fitOffsets(points, shifts, degree)` | Least-squares polynomial fit (`degree` 0, 1, or 2) on centered, standardized `[row col]` coordinates. |
| `resample(sec, modelOrOffsets, sz, method, radius)` | Resamples `sec` using either a fitted `model` struct or a direct `H × W × 2` displacement field. Supports `'linear'` and Hann-windowed `'sinc'` (default half-width 8, [Hanssen & Bamler 1999](https://doi.org/10.1109/36.739168)). Exterior pixels are `NaN`; output preserves input precision. |

## ECEF Orbits, Geolocation & Flat-Earth Phase

### Orbit Interpolation (`Orbit`)

`orbit = ipsart.geometry.Orbit(t, p, v, method)` sorts state vectors by epoch, rejects duplicates and extrapolation, and provides analytic position, velocity, and acceleration via `[pos, vel, acc] = orbit.interpolate(tq)`:

- **`'hermite'` (default)**: piecewise cubic Hermite interpolation using supplied positions and velocities—sub-millimetre accurate for 10 s state spacing (e.g., Sentinel-1 POEORB).
- **`'lagrange'`**: local centered polynomial interpolation over up to 8 neighboring state vectors (degree $\le 7$)—recommended for sparse 30–60 s state vectors (e.g., ALOS-2, ERS, Envisat).

### Range–Doppler Positioning & Geodetic Height

Following [Curlander (1982)](https://doi.org/10.1109/TGRS.1982.350455), `groundPoint(orbit, t, range, seed, axes, height)` solves the zero-Doppler, slant-range, and geodetic-height system by Newton's method:

$$\hat{\mathbf{v}} \cdot (\mathbf{x} - \mathbf{p}) = 0, \qquad \|\mathbf{x} - \mathbf{p}\| = R, \qquad h_{\text{geod}}(\mathbf{x}) = h$$

All three residuals are in metres with unit-vector Jacobian rows $[\hat{\mathbf{v}};\; (\mathbf{x}-\mathbf{p})/R;\; \hat{\mathbf{n}}(\mathbf{x})]$. The default ellipsoid is WGS84 (`[6378137 6356752.314245179]`) with `height = 0` (flat-earth reference). A nearby ECEF `seed` selects the look side.

Reverse positioning `[t, R] = radarCoordinates(orbit, xyz)` finds the unique bracketed zero-Doppler crossing along the orbit arc using safeguarded Newton–bisection. The geometric model currently omits squint, atmospheric propagation delays, and light-travel motion.

### Radar Grid, Baselines & Sampled Phase Fit

- **`[t, R] = radarGrid(row, col, t0, prf, nearRange, fs)`**: maps 1-based radar indices via $t = t_0 + (r - 1)/\mathrm{PRF}$ and $R = R_0 + (c - 1)\,c_0 / (2 f_s)$ with $c_0 = 299792458\text{ m/s}$ and range sampling rate $f_s$ (Hz).
- **`info = baseline(refOrbit, secOrbit, time, points, axes)`**: computes the ECEF baseline $\mathbf{B} = \mathbf{p}_{\text{sec}} - \mathbf{p}_{\text{ref}}$, unit LOS vector $\hat{\mathbf{l}}$, parallel baseline $B_\parallel = \mathbf{B}\cdot\hat{\mathbf{l}}$, signed perpendicular baseline $B_\perp$ (outward in the zero-Doppler plane), along-track baseline, local ellipsoidal incidence angle, and off-nadir look angle (degrees).
- **`[phase, points, tSec] = referencePhase(ref, sec, time, range, seed, lambda, axes, height)`**: evaluates the exact unwrapped reference phase
  $$\phi_{\text{ref}} = \frac{4\pi}{\lambda}(R_{\text{sec}} - R_{\text{ref}})$$
  at scalar or gridded `height`, warm-starting each pixel from the previous converged ground point.
- **`samplePhase` / `fitPhase(samples, degree)` / `evaluatePhase(model, t, R, ref)`**: fits a total-degree polynomial (default `degree = 5`, 21 monomials) on a coarse time–range sample grid and validates residuals on independent held-out points. See [examples/geometryExample.m](../examples/geometryExample.m).

## Interferogram, Coherence & Filtering

- **`interferogram(ref, sec)`**: computes $z = s_{\text{ref}} s_{\text{sec}}^*$ ([Rosen et al. 2000](https://doi.org/10.1109/5.838084)).
- **`removePhase(z, phase)`**: flattens an interferogram via $z \exp(-i\phi)$ for scalar or per-pixel phase in radians.
- **`coherence(ref, sec, window, phase)`**: computes complex sample coherence over finite pairs in an odd rectangular window ([Just & Bamler 1994](https://doi.org/10.1364/AO.33.004361)):
  $$\gamma = \frac{\sum z \exp(-i\phi)}{\sqrt{\sum |s_{\text{ref}}|^2 \sum |s_{\text{sec}}|^2}}.$$
- **`goldstein(z, alpha, block, smooth)`**: 50%-overlap Goldstein–Werner spectral filter ([Goldstein & Werner 1998](https://doi.org/10.1029/1998GL900033)) using separable $\sin^2$ synthesis windows. Pass odd `smooth` (default `1` = unsmoothed; e.g., `3` or `5`) to boxcar-smooth $|F|$ before weighting by $(|F|/\max|F|)^\alpha$. `alpha = 0` returns the input unchanged.
