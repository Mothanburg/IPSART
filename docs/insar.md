# Interferometry & Orbit Geometry Guide (`+insar`, `+geometry`)

IPSART exposes every InSAR pre-stacking, subpixel registration, resampling, orbit interpolation, geolocation, baseline, flat-earth phase, and filtering step as a standalone MATLAB function—so you can inspect, replace, or benchmark any individual stage.

---

## 1. Coordinate & Sign Conventions

Before running any InSAR or geometry function, keep these three conventions in mind:

- **Image indices**: 1-based `[row col]` (matching MATLAB matrix indexing).
- **Offset sign**: displacements $(\Delta r, \Delta c)$ point **from reference to secondary** in pixels—resampling evaluates the secondary image at $(r + \Delta r,\; c + \Delta c)$.
- **Orbits & ground points**: **double-precision ECEF** in metres (`m`), metres/second (`m/s`), and seconds (`s`) relative to a common epoch.

---

## 2. Multi-SLC Pre-Stacking (`stackCreating`)

When you have multiple SLCs covering roughly the same area with large integer shifts (e.g., from coarse orbit alignment or a known corner reflector / tie point), use `stackCreating` (analogous to ESA SNAP *Stack Creating*) to crop all images onto their exact common overlapping footprint before subpixel registration:

```matlab
% Suppose a common target sits at [row col] = [120 200] in ref,
% [124 195] in sec1, and [118 203] in sec2:
[rOut, s1Out, s2Out] = ipsart.insar.stackCreating( ...
    ref, [120 200], sec1, [124 195], sec2, [118 203]);

refCrop  = rOut.image;     % cropped images now share identical size
sec1Crop = s1Out.image;
% rOut.rowSkip and rOut.colSkip record how many leading rows/cols were trimmed
```

---

## 3. Subpixel Coregistration, Resampling & Interferogram Filtering

```matlab
% 1. Pick well-distributed tie points away from image borders (margin >= radius + search)
pts = ipsart.insar.controlPoints(ref, 24, 24);

% 2. Integer coarse matching via normalized amplitude cross-correlation
%    radius and search accept a scalar or rectangular [rRow rCol]
[coarse, quality, scoreCube] = ipsart.insar.coarseOffsets(ref, sec, pts, 16, 6);

% 3. Subpixel refinement (choose ONE):
%    - dftOffsets: coherent complex upsampled DFT (best for coherent SLC pairs)
%    - fineOffsets: fast 3-point parabolic amplitude refinement (when phase is noisy)
shifts = ipsart.insar.dftOffsets(ref, sec, pts, coarse, 16);
% shifts = ipsart.insar.fineOffsets(coarse, scoreCube);

% 4. Reject low-correlation and MAD outliers, then fit affine (degree 1) or quadratic (2) warp
keep  = ipsart.insar.inliers(shifts, quality);
model = ipsart.insar.fitOffsets(pts(keep, :), shifts(keep, :), 1);

% 5. Resample secondary SLC ('sinc' uses Hann-windowed sinc, half-width 8; or 'linear')
%    Tip: you can also pass a direct H x W x 2 displacement field instead of `model`!
secAligned = ipsart.insar.resample(sec, model, size(ref), 'sinc');

% 6. Form interferogram, remove reference phase (scalar or HxW in radians),
%    estimate coherence, and apply Goldstein spectral filtering
z        = ipsart.insar.interferogram(ref, secAligned);
flat     = ipsart.insar.removePhase(z, refPhase);
gamma    = ipsart.insar.coherence(ref, secAligned, [7 7], refPhase);
filtered = ipsart.insar.goldstein(flat, 0.5, 32, 3);   % alpha=0.5, block=32, smooth=3
```

**Parameter tips**:
- `goldstein(z, alpha, block, smooth)`: `alpha` in `[0, 1]` controls filter strength (`0.5` is a safe starting point; `0` leaves `z` unchanged); `block` is patch size (typically `32` or `64`); odd `smooth` (e.g., `3` or `5`, default `1`) boxcar-smooths $|F|$ before weighting.
- `resample`: exterior out-of-bounds pixels are filled with `NaN`, and output preserves `single` or `double` precision.

---

## 4. Orbit Interpolation, Flat-Earth Phase, and Baselines

### Choosing an Orbit Interpolator (`Orbit`)

Construct an `Orbit` from state-vector times `t` (s), ECEF positions `p` ($N \times 3$, m), and velocities `v` ($N \times 3$, m/s):

- **Dense 10 s orbits (e.g., Sentinel-1 POEORB)**: use default `'hermite'` (piecewise cubic Hermite using both position and velocity, sub-millimetre accuracy).
- **Sparse 30–60 s orbits (e.g., ALOS-2, ERS, Envisat)**: use `'lagrange'` (local centered polynomial over up to 8 state vectors, degree $\le 7$).

```matlab
refOrb = ipsart.geometry.Orbit(t1, p1, v1, 'hermite');    % or 'lagrange' for 60 s orbits
secOrb = ipsart.geometry.Orbit(t2, p2, v2, 'hermite');
[pos, vel, acc] = refOrb.interpolate(tQuery);
```

### Geolocation, Baselines & Fast Full-Scene Flat-Earth Phase

```matlab
% 1. Map radar [row col] to zero-Doppler time (s) and slant range (m)
[tPx, rPx] = ipsart.geometry.radarGrid(row, col, t0, prf, nearRange, fs);

% 2. Zero-Doppler geolocation on WGS84 ellipsoid (height = 0 m) or with DEM height (m)
xyzEllip = ipsart.geometry.groundPoint(refOrb, tPx, rPx, seed);
xyzDem   = ipsart.geometry.groundPoint(refOrb, tPx, rPx, seed, [], demHeight);

% 3. Compute perpendicular/parallel baselines, LOS vector, and local incidence angle
info = ipsart.geometry.baseline(refOrb, secOrb, tPx, xyzEllip);
fprintf('B_perp = %.1f m, B_par = %.1f m, Incidence = %.2f deg\n', ...
    info.perpendicular(1), info.parallel(1), info.incidence(1));

% 4. Fast full-scene flat-earth phase: evaluate exact phase on a coarse grid,
%    fit a degree-5 polynomial, and evaluate across all image pixels
samples = ipsart.geometry.samplePhase(refOrb, secOrb, coarseTimes, coarseRanges, seed, lambda);
[phaseModel, trainErr] = ipsart.geometry.fitPhase(samples, 5);
refPhase = ipsart.geometry.evaluatePhase(phaseModel, tGrid, rGrid);
```

> Need exact topographic reference phase directly at gridded DEM heights `heightGrid` (m) without polynomial approximation? Call:
> `[phase, xyz, tSec] = ipsart.geometry.referencePhase(refOrb, secOrb, tGrid, rGrid, seed, lambda, [], heightGrid);`

---

## 5. Function Cheat Sheet & Mathematical Formulas

### Function Summary

| Function | Role |
|---|---|
| `stackCreating(ref, refPt, sec1, secPt1, ...)` | Crops multiple SLCs by integer tie-point shifts onto their exact common overlap. |
| `controlPoints(slc, spacing, margin)` | Selects regular grid centers with non-constant $3 \times 3$ amplitude (`margin >= radius + search`). |
| `coarseOffsets(ref, sec, pts, radius, search)` | Normalized mean-removed amplitude correlation; returns shifts, quality scores, and score cube. |
| `fineOffsets(coarse, scores)` | Separable 3-point parabolic refinement $(l - r)/(2(l - 2m + r))$ around interior amplitude peaks. |
| `dftOffsets(ref, sec, pts, coarse, radius, upsample)` | Coherent Hann-tapered complex upsampled DFT refinement on $\pm 1\text{ px}$ (default `upsample = 50`). |
| `inliers(shifts, quality, minScore, scale)` | Rejects non-finite points, correlation below `minScore` (`0.3`), and MAD outliers beyond $\max(0.25, \text{scale}\cdot 1.4826\,\mathrm{MAD})$. |
| `fitOffsets(points, shifts, degree)` | Standardized least-squares polynomial warp (`degree` 0, 1, or 2). |
| `resample(sec, modelOrOffsets, sz, method, radius)` | `'linear'` or Hann-windowed `'sinc'` (default half-width 8) from a `model` struct or `H × W × 2` field. |
| `Orbit(t, p, v, method)` | Sorts epochs, rejects duplicates/extrapolation; `'hermite'` or `'lagrange'` interpolation. |
| `radarGrid(row, col, t0, prf, nearRange, fs)` | $t = t_0 + (r - 1)/\mathrm{PRF}$, $R = R_0 + (c - 1)c_0/(2 f_s)$, $c_0 = 299792458\text{ m/s}$. |
| `groundPoint(orbit, t, range, seed, axes, height)` | Range–Doppler–height Newton solver (default WGS84 `[6378137 6356752.314245179]`, `height = 0`). |
| `radarCoordinates(orbit, xyz)` | Safeguarded Newton–bisection inverse geolocation returning `[t, R]`. |
| `baseline(refOrbit, secOrbit, time, points, axes)` | Returns `vector`, `los`, `length`, `parallel`, `perpendicular`, `alongTrack`, `incidence`, `lookAngle`. |
| `referencePhase` / `samplePhase` / `fitPhase` / `evaluatePhase` | Exact or polynomial-fitted unwrapped reference phase $\phi_{\text{ref}} = \frac{4\pi}{\lambda}(R_{\text{sec}} - R_{\text{ref}})$. |
| `interferogram` / `removePhase` / `coherence` / `goldstein` | Interferogram $s_{\text{ref}}s_{\text{sec}}^*$, phase flattening $z e^{-i\phi}$, complex coherence, and 50%-overlap Goldstein filter. |

### Key Equations & References

- **Range–Doppler–Height Geolocation** ([Curlander 1982](https://doi.org/10.1109/TGRS.1982.350455)): solves
  $$\hat{\mathbf{v}} \cdot (\mathbf{x} - \mathbf{p}) = 0, \qquad \|\mathbf{x} - \mathbf{p}\| = R, \qquad h_{\text{geod}}(\mathbf{x}) = h$$
  with all three residuals in metres and unit-vector Jacobian rows $[\hat{\mathbf{v}};\; (\mathbf{x}-\mathbf{p})/R;\; \hat{\mathbf{n}}(\mathbf{x})]$. A nearby ECEF `seed` selects the look side. The model currently omits squint, atmospheric propagation delays, and light-travel motion.
- **Unwrapped Reference Phase** ([Rosen et al. 2000](https://doi.org/10.1109/5.838084)):
  $$\phi_{\text{ref}} = \frac{4\pi}{\lambda}(R_{\text{sec}} - R_{\text{ref}}).$$
- **Complex Sample Coherence** ([Just & Bamler 1994](https://doi.org/10.1364/AO.33.004361)):
  $$\gamma = \frac{\sum s_{\text{ref}} s_{\text{sec}}^* \exp(-i\phi)}{\sqrt{\sum |s_{\text{ref}}|^2 \sum |s_{\text{sec}}|^2}}.$$
- **Other References**: [Guizar-Sicairos et al. (2008)](https://doi.org/10.1364/OL.33.000156) (subpixel DFT registration); [Hanssen & Bamler (1999)](https://doi.org/10.1109/36.739168) (sinc interpolation); [Goldstein & Werner (1998)](https://doi.org/10.1029/1998GL900033) (Goldstein–Werner spectral filter).
