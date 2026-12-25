# IPSART

[![CI](https://github.com/Mothanburg/IPSART/actions/workflows/ci.yml/badge.svg)](https://github.com/Mothanburg/IPSART/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![MATLAB](https://img.shields.io/badge/MATLAB-R2024b%2B-orange.svg)](https://www.mathworks.com/)

[简体中文](README.zh-CN.md) · [Changelog](CHANGELOG.md) · [Contributing](CONTRIBUTING.md)

**IPSART** (*Interferometric and Polarimetric Synthetic Aperture Radar Tools*) is a research-first **MATLAB + C++20 MEX** library for low-level SAR algorithm development.

It is intentionally **not** an end-to-end ESA SNAP replacement. Instead, IPSART gives researchers working on **polarimetry, flat-earth / orbit geometry, atmospheric correction, and SAR imaging** transparent, composable primitives where every intermediate quantity—covariance planes, directional Lee weights, tie-point correlation cubes, baselines, or reference phase fits—can be inspected, replaced, or benchmarked directly.

> Query `ipsart.version()` for the installed version and `ipsart.capabilities()` for available native modules and precision support. The legacy global API remains available under tag `v0.01`.

## Capabilities & Roadmap

| Research Area | Target | Included Primitives |
|---|---|---|
| **Polarimetry** (`+polsar`, `+sar`, `+experimental`) | **`v0.1.0`** | Packed Hermitian `C2–C4`/`T2–T4` value objects, packed basis transform, multilook, `lookNumber`, `labelPooling`, inspectable Refined Lee (real ENL), full- & dual-pol Cloude–Pottier, Freeman–Durden, Yamaguchi, G4U, Wishart/$G^0$, PolBPT, dual-pol model-based decomposition |
| **Flat-Earth, Orbit Geometry & Core InSAR** (`+geometry`, `+insar`) | **`v0.1.0`** | ECEF `Orbit` (Hermite & Lagrange), zero-Doppler `groundPoint` (ellipsoid + geodetic height), `radarCoordinates`, `baseline` ($B_\perp, B_\parallel$, LOS, incidence), sampled polynomial phase fit, `stackCreating`, coarse/parabolic/DFT registration, linear & Hann-sinc resampling, coherence, Goldstein filtering |
| **Atmospheric Correction** (`+atmosphere`) | `v0.2.0` | Stratified tropospheric phase–elevation regression, turbulent APS separation, phase-closure diagnostics |
| **SAR Imaging** (`+imaging`) | `v0.3.0` | Point-target echo synthesis, pulse compression, RDA/CSA/BP primitives, IRW/PSLR/ISLR metrics |

## Quick Start

The portable implementation requires only **Base MATLAB R2024b+** (no Statistics, Image, Signal, or Parallel Computing Toolbox) and runs under GNU Octave for cross-language verification.

From a source checkout, add `toolbox` to your path:

```matlab
addpath toolbox

rng(42);
slc = @() complex(randn(90, 120), randn(90, 120));

C = ipsart.polsar.fromChannels('C3', slc(), slc(), slc());
L = ipsart.sar.multilook(C, [3 2]);
T = L.transform();
F = ipsart.polsar.refinedLee(T, 6.5);

[H, alpha, A] = ipsart.polsar.cloudePottier(F);
[Ps, Pd, Pv, Ph] = ipsart.polsar.g4u(F);

image(ipsart.visualization.pauliRGB(F, 'percentile'));
axis image;
```

Four self-contained synthetic examples are included under `examples/`:

```matlab
addpath toolbox examples
pol    = polsarExample();
pair   = insarExample();
fit    = geometryExample();
timing = accelerationExample();
```

For ENVI rasters (BSQ/BIL/BIP, real or interleaved complex), use `ipsart.io.readEnvi` and `ipsart.io.writeEnvi`.

## Documentation

| Guide | What it covers |
|---|---|
| [Polarimetry](docs/polsar.md) | Scattering conventions, `Matrix` objects, multilook, Refined Lee, H/α/A, model decompositions, visualization |
| [Interferometry & Geometry](docs/insar.md) | `stackCreating`, subpixel registration, resampling, ECEF orbits, flat-earth/topographic phase, baselines, filtering |
| [Native Acceleration](docs/native.md) | Prebuilt CPU MEX installation, backend selection, source builds (CMake/C++20/Vulkan), packaging |
| [Validation & Real Scenes](docs/validation.md) | Verification levels, Rio Branco ALOS & Etna InSAR benchmarks, custom MAT fixture format |

Run the portable test suite from the repository root with `buildtool test` (MATLAB) or:

```sh
octave --quiet --eval "addpath toolbox tests examples; regression"
```

## Citation & License

If you use IPSART in academic work, please cite Yinghao Hu, *IPSART*, recording the version from `ipsart.version()`. Metadata is available in [CITATION.cff](CITATION.cff) and [docs/IPSART.bib](docs/IPSART.bib).

Released under the [MIT License](LICENSE). See [THIRD_PARTY.md](THIRD_PARTY.md) for third-party notices (Eigen, OpenMP, Vulkan, and public test scenes).
