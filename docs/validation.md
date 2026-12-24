# Validation

From a source checkout run `buildtool test`. To see the optional fixture as an individual MATLAB test run `addpath toolbox tests` and `runtests('tests/testIPSART.m')`.

| Level | Checks |
|---|---|
| Mathematical | Hermitian and unitary invariants, pure scattering targets, rank-deficient entropy, zero powers and conservation |
| Synthetic | Irregular-time analytic orbits, independently specified WGS84 point, baseline phase sign, shifts, overlapping FFT filtering, ENVI round trips and a generated fixture |
| Differential | Both floating precisions, complex and matrix images, 2–4 channels, uneven tiles and halo seams. Native tests compare directly to CPU. MATLAB compares each loaded module to the portable functions. |
| Real acquisition | Set IPSART_SCENE to a trusted MAT file. Without a supplied scene the real-data test is skipped. |

Module tests write [JUnit XML](https://www.mathworks.com/help/matlab/ref/matlab.unittest.plugins.xmlplugin-class.html) under `build/`. See [public scene results](scenes.md) for reproducible acquired data. The optional MAT fixture below additionally exercises orbit and registration paths.

## Scene fixture

Use `result = realScene(file)` with `toolbox` and `tests` on the path. The two experiments may use separate calibrated acquisitions in one MAT file. Provide the following variables.

| Variables | Contract |
|---|---|
| hh, hv, vv | Equal-size complex reciprocal channels for a representative crop, at least 3 × 3 |
| ref, sec | Finite complex SLC chips with textured overlap, residual shifts within ±8 pixels and at least three noncollinear inlier grid points. Start with 128 × 128 or larger. |
| rows, cols | One-based reference vectors defining a small contiguous interior region for geometry |
| t1, p1, v1, t2, p2, v2 | Per-orbit double epochs (s), N × 3 ECEF positions (m) and velocities (m/s) covering the region |
| t0, prf, nearRange, fs, lambda | Reference first-line epoch on t1's time axis, pulse rate (Hz), first slant range (m), two-way sample rate (Hz) and wavelength (m) |
| seed | 1 × 3 double ECEF point (m) near the target on the correct look side |

The experiment checks entropy, energy balance and coherence bounds. It returns powers, offset model, phase, flattened and filtered interferograms, and complex coherence. Record sensor, acquisition identifiers, calibration, region, reference control points, residuals and differences against independent products with your results. Physical bounds alone cannot establish geolocation or classification accuracy.

## Development measurements

On Linux with Octave 8.4, GCC 12/13 and Mesa llvmpipe, CPU-only CTest without OpenMP and combined OpenMP CPU and Vulkan CTest passed. Portable, CPU-only and combined Octave MEX regressions passed. These results leave MATLAB ABI, Windows and physical GPU verification open.

| Deterministic check | Observed | Limit |
|---|---:|---:|
| DFT RMS displacement, band-limited 128 × 128 complex texture, 49 × 49 chips, three shifts | 0.01291 px | <0.05 px |
| Hann sinc, half-width 8, maximum relative amplitude error | 1.68e−4 | <0.002 |
| Same sinusoid, maximum phase error | 8.37e−5 rad | <0.002 rad |
| Fifth-degree phase fit, 56 training and 12 independent points, maximum held-out error | 1.17e−7 rad | <0.01 rad |

The local software benchmark exercised both precisions and C2, C3, C4 at 64 and 256 pixels per side with two timed calls per case. The selected device was llvmpipe (LLVM 20.1.2, 256 bits), raw driver version 104865800. In the 256 × 256 double C4 Lee case the median full-call times were 131.44 ms portable, 10.94 ms CPU and 20.79 ms software Vulkan. Both native results matched the reference exactly on this input. Timings depend on system load and tile size. See the [hardware procedure](native.md).
