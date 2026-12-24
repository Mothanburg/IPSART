# Validation

From a source checkout run `buildtool test`. To see the optional fixture as an individual MATLAB test run `addpath toolbox tests` and `runtests('tests/testIPSART.m')`.

| Level | Checks |
|---|---|
| Mathematical | Hermitian and unitary invariants, pure scattering targets, rank-deficient entropy, zero powers and conservation |
| Synthetic | Irregular-time analytic orbits, independently specified WGS84 point, baseline phase sign, shifts, overlapping FFT filtering, ENVI round trips and a generated fixture |
| Differential | Both floating precisions, complex and matrix images, 2–4 channels, uneven tiles and halo seams. Native tests compare directly to CPU. MATLAB compares each loaded module to the portable functions. |
| Real acquisition | Set IPSART_SCENE to a trusted MAT file. Without a supplied scene the real-data test is skipped. |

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

## Local observations

GCC 12.4 without OpenMP and GCC 13.3 with OpenMP passed CPU and Mesa software Vulkan tests on Linux. A CPU-only debug build also passed. Octave 8.4 loaded locally compiled Octave MEX adapters. The source tests and generated fixture passed there. These runs do not establish MATLAB ABI compatibility or physical GPU performance.

One exploratory 256 × 256 FP32 C3 run using the example in [native.md](native.md), five timed repetitions and GCC 13, gave the following warmed medians. The MATLAB-language column was run under Octave.

| Operation | Portable ms | CPU ms | Software Vulkan ms | Relative max error vs portable, Vulkan |
|---|---:|---:|---:|---:|
| 2 × 2 multilook | 3.23 | 1.86 | 2.07 | 6.6e−8 |
| Lee, L = 4 | 48.61 | 2.94 | 12.18 | 3.33e−6 |

Lee used 4,718,592 bytes of Vulkan buffers with approximately 0.63 ms of host transfers. Both choices remained CPU. Rerun on the target machine. For the physical GPU job provision a trusted runner labelled `ipsart-gpu` with MATLAB, Eigen, CMake, Vulkan SDK and vulkaninfo. Select only physical ICDs. Dispatch from the default branch. The job saves the device summary, MATLAB version and benchmark report.
