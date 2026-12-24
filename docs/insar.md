# Interferometry and geometry

Supply two complex single-look images with comparable sampling and texture. Image coordinates are one-based [row column]. Displacements point from reference to secondary. The two components are in pixels.

```matlab
rng(1)
ref = randn(100)+1i*randn(100);
sec = circshift(ref,[2 -3])*exp(-0.6i);
p = ipsart.insar.controlPoints(ref,16,16);
[d,q,score] = ipsart.insar.coarseOffsets(ref,sec,p,8,6);
[fine,peak] = ipsart.insar.dftOffsets(ref,sec,p,d,8);
keep = ipsart.insar.inliers(fine,q);
model = ipsart.insar.fitOffsets(p(keep,:),fine(keep,:),1);
[aligned,delta] = ipsart.insar.resample(sec,model,size(ref),'sinc');
z = ipsart.insar.interferogram(ref,aligned);
flat = ipsart.insar.removePhase(z,0.6);
gamma = ipsart.insar.coherence(ref,aligned,[7 7],0.6);
filtered = ipsart.insar.goldstein(flat,0.5,32);
```

## Registration

[Subpixel registration background](https://doi.org/10.1364/OL.33.000156). Integer matching uses normalized amplitude correlation. For coherent complex chips, `dftOffsets(ref,sec,points,coarse,radius,upsample)` removes the chip means and applies a separable Hann taper. It evaluates the inverse DFT of FFT(secondary) × conj(FFT(reference)) on a ±1 pixel neighborhood of the coarse peak. The default upsampling factor is 50. The second output is the normalized peak magnitude. Invalid or constant chips give NaN. Local phase ramps, decorrelation and small chips can bias this estimate. Use `fineOffsets(d,score)` for the amplitude-only parabola.

1. On a regular grid retain centers with nonconstant 3 × 3 amplitude. Set margin ≥ chip radius + search radius. Out-of-support and constant chips produce NaN displacements.
2. For each integer displacement maximize the dot product of mean-removed amplitude chips divided by the product of their norms. Inspect the returned score cube before accepting peaks. For adjacent scores l,m,r the fractional correction is (l − r)/(2(l − 2m + r)). Flat or search-boundary peaks retain their integer coordinate.
3. By default require score ≥ 0.3 and componentwise distance to the median ≤ max(0.25, 3.5 × 1.4826 MAD). This global screen assumes modest spatial variation. Substitute your own mask for strong gradients.
4. Fit a constant, affine or quadratic model by least squares on centered, standardized row and column coordinates. Rank deficiency errors. The quadratic design adds row², column² and their product. Resampling evaluates the secondary at (row + Δrow, column + Δcolumn) with bilinear complex interpolation. Outside support is NaN. For strongly varying carrier phase, remove the carrier first or supply another interpolator.

For [windowed sinc interpolation](https://doi.org/10.1109/36.739168), pass `'sinc'` as the fourth argument and optionally a positive integer half-width (default 8) as the fifth. Each axis uses sinc(d) × (1 + cos(πd/radius))/2. Drop taps beyond the image and normalize remaining weights separately in each axis. Exterior query coordinates stay NaN. Interpolate real and imaginary components with identical weights.

## ECEF geometry

[Range-Doppler positioning](https://doi.org/10.1109/TGRS.1982.350455). Supply double seconds from a declared epoch, metres and m/s, and an Earth-fixed Cartesian frame. For datetimes use `seconds(times-epoch)` with the same epoch for orbit and image. Each orbit may use its own epoch when positioned independently. State rows are sorted by actual epoch. Duplicates and extrapolation are rejected. Use a single acquisition arc bracketing a unique zero-Doppler root.

For interval length Δ and fractional time u, set d = (p₁ − p₀)/Δ, b = 3d − 2v₀ − v₁ and c = v₀ + v₁ − 2d. Cubic Hermite interpolation returns p₀ + Δu(v₀ + u(b + uc)) and its first two analytic derivatives. This interpolates supplied velocities without a global polynomial fit.

For sensor position p and velocity v solve v·(x − p) = 0, ‖x − p‖ = R and (x₁² + x₂²)/a² + x₃²/b² = 1 by scaled Newton steps. The default WGS84 axes in metres are 6378137 and 6356752.314245179. A nearby ECEF seed chooses the look side. Singular or nonconvergent intersections raise an error. Reverse positioning uses a bracketed Newton solve with derivative v·v + acceleration·(p − x), bisecting if a step would leave the bracket. The model omits terrain, squint, propagation delays and motion during light travel.

```matlab
t = [100;165;230];
p = [7e6+0*t 7500*(t-165) 0*t];
v = [0*t 7500+0*t 0*t];
primary = ipsart.geometry.Orbit(t,p,v);
secondary = ipsart.geometry.Orbit(t,p+[25 0 0],v);
[pos,vel,acc] = primary.interpolate(165.01);
seed = [6378137*cos(0.06) 0 6356752.314245179*sin(0.06)];
R0 = norm(seed-p(2,:));
[row,col] = ndgrid(1:4,1:5);
[time,R] = ipsart.geometry.radarGrid(row,col,165,1000,R0,3e7);
xyz = ipsart.geometry.groundPoint(primary,time(1),R(1),seed);
[ts,Rs] = ipsart.geometry.radarCoordinates(secondary,xyz);
[phase,points,tSecondary] = ipsart.geometry.referencePhase( ...
    primary,secondary,time,R,seed,0.056);
```

The grid uses t = t₀ + (row − 1)/PRF, R = R₀ + (column − 1)c/(2 fₛ), c = 299792458 m/s. Pass matching time and slant-range grids. Returned points are N × 3 in column-major pixel order. Use small regions for per-pixel solves.

### Sampled reference phase

Use `samples = ipsart.geometry.samplePhase(primary,secondary,times,ranges,seed,lambda)` for the Cartesian product of time and range vectors. The output includes ECEF points and secondary epochs. Fit the unwrapped phase in radians with `[model,training] = ipsart.geometry.fitPhase(samples)`. The model uses all 21 monomials of total degree at most five, centered and scaled to the sampled extents. Rank-deficient samples are rejected. Start with at least six distinct coordinates per axis.

Use different positions for `[phase,held] = ipsart.geometry.evaluatePhase(model,time,range,reference)`. Inspect `held.error`, `held.rmse` and `held.maxAbs`. Omit the last argument and second output for prediction alone. Avoid extrapolation and reduce the fitted area if independent errors are too large. See [geometryExample](../examples/geometryExample.m).

## Interferogram, coherence and filtering

For SLC phase −4πR/λ, [reference times conjugate secondary](https://doi.org/10.1109/5.838084) has reference phase φ = 4π(Rsecondary − Rreference)/λ in radians. Multiply z by exp(−iφ) to remove it. The synthetic example substitutes a constant. For a scene, use the geometry output on exactly the same reference pixels.

[Complex coherence](https://doi.org/10.1364/AO.33.004361) is Σ(z exp(−iφ))/√(Σ|ref|² Σ|aligned|²) on finite pairs in an odd rectangular window truncated at edges. The phase argument defaults to zero. Zero power gives NaN. Use abs(gamma) for magnitude.

[Goldstein–Werner filtering](https://doi.org/10.1029/1998GL900033) uses even blocks with 50% overlap. This variant weights each Fourier coefficient F by (|F|/max|F|)^α without spectral smoothing, then combines inverse transforms with normalized separable sine-squared windows. Exterior samples and missing data are zero-filled for transforms, missing centers remain NaN. α = 0 is the identity. α up to 1 strengthens weighting and changes amplitude.
