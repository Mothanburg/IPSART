# Changelog

All notable changes to IPSART are documented here.

## 0.1.1

### Documentation & Onboarding
- Rewrote `README.md` and `README.zh-CN.md` from a SAR researcher's perspective: added a clear guide to the Release files (`.mltbx`, `win64.zip`, `glnxa64.zip`), step-by-step zero-compile C++ acceleration setup (Command Window & MATLAB Set Path GUI), verification snippets, and copy-pasteable full-pol, Sentinel-1 dual-pol, and InSAR recipes.
- Restructured `docs/native.md` (separating everyday prebuilt acceleration from advanced source builds), `docs/polsar.md` (adding MATLAB SLC, ENVI `.bin/.hdr`, and PolSARpro `T3` data loading recipes plus a function/parameter cheat sheet), `docs/insar.md` (task-oriented `stackCreating`, registration, orbit/baseline, and flat-earth workflows), and `docs/validation.md`.

### Release Automation
- Updated `scripts/release.py` and `.github/workflows/ci.yml` to automatically generate GitHub Release notes combining the download quick-reference table with the matching `CHANGELOG.md` section.

## 0.1.0

### Architecture & API
- Migrated the global `v0.01` functions into the `+ipsart` package namespace (`PascalCase` classes, `lowerCamelCase` functions) with zero specialist MATLAB toolbox dependencies and full GNU Octave compatibility.
- Introduced packed Hermitian value objects (`C2`–`C4`, `T2`–`T4`) with direct packed real-plane basis transforms, channel metadata, `imageSize()`, `crop()`, and `castPrecision()`.
- Replaced the legacy OpenCL bridge with standalone C++20/OpenMP CPU and experimental Vulkan compute backends (`ipsart_cpu` / `ipsart_vulkan`), unified `'auto'` dispatch (using installed CPU MEX by default), size-bucketed session profiles, and safe `mexAtExit` Vulkan cleanup.
- Added cross-language formatting configurations (`.editorconfig`, `.clang-format`, `.gersemirc`, `miss_hit.cfg`, `scripts/format.sh`) and consolidated documentation.

### Scientific & Algorithmic Additions
- **Polarimetry**: inspectable Refined Lee components (`leeDirection`, `leeStatistics`, `leeWeight`) with non-integer ENL support; dual-pol `C2` (`VV`/`VH`, `HH`/`HV`) Cloude–Pottier support and MATLAB `pageeig` vectorization; rewritten `lookNumber`, `labelPooling`, `histStretch` (pure Base MATLAB percentile), `hist2d`, `pauliRGB` scaling options, and `dualPolModelBased` (with channel-order invariance and fixed quadratic volume root).
- **Interferometry & Geometry**: `stackCreating` tie-point pre-stacking; rectangular `coarseOffsets`; local complex `dftOffsets`; Hann-windowed `sinc` and displacement-field `resample`; optional Goldstein spectral magnitude smoothing; local high-order `Orbit` Lagrange interpolation; exact geodetic height `height` in `groundPoint`/`referencePhase`; `baseline` geometry ($B_\perp, B_\parallel$, LOS, incidence); variable-degree `fitPhase`; and flexible ENVI header I/O.

### Breaking Changes & Numerical Fixes vs. `v0.01`
The `v0.01` tag preserves the original global API. Start a clean MATLAB session with only `toolbox` on the path when upgrading. Key numerical bugs fixed since `v0.01`:
- **Basis scaling**: fixed unnormalized Pauli transforms in `C2`/`T2`/`T3`/`T4` (direct `T3` previously doubled cross-pol power).
- **Cloude–Pottier**: fixed eigenvalue probability filtering and now rejects indefinite inputs instead of taking `abs(lambda)`.
- **Model decompositions**: fixed NaN propagation in inactive branches and co-pol ratio computation in Freeman–Durden / Yamaguchi / G4U; fixed channel-order handling and the missing factor of 2 in the volume quadratic of `dualPolModelBased`.
- **Refined Lee**: fixed asymmetric signed gradients and constant-zero weight clamping (`min(0, max(b, 1))`).
- **Registration & Orbit**: fixed cross-correlation shift sign convention, irregular-epoch interpolation, axis ordering, and zero-Doppler positioning accuracy.
