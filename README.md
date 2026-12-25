# IPSART

[![CI](https://github.com/Mothanburg/IPSART/actions/workflows/ci.yml/badge.svg)](https://github.com/Mothanburg/IPSART/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/Mothanburg/IPSART)](https://github.com/Mothanburg/IPSART/releases)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![MATLAB](https://img.shields.io/badge/MATLAB-R2024b%2B-orange.svg)](https://www.mathworks.com/)

[简体中文](README.zh-CN.md) · [Releases](https://github.com/Mothanburg/IPSART/releases) · [Changelog](CHANGELOG.md) · [Contributing](CONTRIBUTING.md)

**IPSART** (*Interferometric and Polarimetric Synthetic Aperture Radar Tools*) is a research-first **MATLAB** library (with optional prebuilt **C++20** acceleration) for SAR algorithm development.

It is intentionally **not** a black-box ESA SNAP replacement. Instead, IPSART gives researchers studying **polarimetry, flat-earth / orbit geometry, atmospheric correction, and SAR imaging** clean, formula-transparent MATLAB functions where every intermediate quantity—covariance/coherency matrices, Lee filtering directions and weights, tie-point offsets, baselines, or reference phase fits—can be inspected, modified, and benchmarked directly.

- **Zero extra MATLAB toolboxes required**: runs on Base MATLAB R2024b+ only (no Image, Signal, Statistics, or Parallel Computing Toolbox needed).
- **No C++ compiler required**: prebuilt C++ OpenMP acceleration binaries for Windows and Linux are included on the Releases page.

---

## 1. Download & Install (1 Minute)

Open the [**GitHub Releases**](https://github.com/Mothanburg/IPSART/releases) page. You will see four files—here is what each one is for:

| File | Do I need it? | What to do |
|---|---|---|
| **`IPSART-0.1.1.mltbx`** | **Yes (everyone)** | Download and **double-click** it (or drag it into MATLAB) to install the toolbox. |
| **`IPSART-0.1.1-win64.zip`** | Optional *(Windows C++ speedup)* | Unzip anywhere, then add its `bin` folder to your MATLAB path (see Section 2). |
| **`IPSART-0.1.1-glnxa64.zip`** | Optional *(Linux C++ speedup)* | Unzip anywhere, then add its `bin` folder to your MATLAB path (see Section 2). |
| `SHA256SUMS` | Optional | File checksums for verification; safe to ignore for normal use. |

> **macOS users**: install `IPSART-0.1.1.mltbx` directly—all functions work out of the box in pure MATLAB. (Prebuilt C++ `.zip` archives are currently provided for Windows x64 and Linux x64; macOS users can optionally build from source via [docs/native.md](docs/native.md#building-from-source-advanced).)

**Verify your installation** in the MATLAB Command Window:

```matlab
ipsart.version()   % should print '0.1.1'
```

*(Prefer using Git source instead of `.mltbx`? Clone the repo and run `addpath('toolbox')`.)*

---

## 2. Enable C++ Acceleration (Optional, No Compiler Needed)

If you process large SAR scenes, the optional C++20/OpenMP add-on speeds up the five heaviest operations—`multilook`, `refinedLee`, `cloudePottier`, `yamaguchi`, and `g4u`—with **identical numerical results** and **zero changes to your MATLAB code**.

1. Download the `.zip` matching your operating system from [Releases](https://github.com/Mothanburg/IPSART/releases) (`win64.zip` on Windows, `glnxa64.zip` on Linux) and unzip it to any permanent folder, e.g., `D:\tools\IPSART-cpu` or `~/tools/IPSART-cpu`.
2. Add its `bin` subfolder to MATLAB's search path (choose either method):
   - **MATLAB GUI (recommended)**: click **Home → Set Path → Add Folder…**, select the unzipped `bin` folder, and click **Save** (MATLAB handles user-folder permissions automatically).
   - **Command Window** *(replace the path with where you unzipped it)*:
     ```matlab
     addpath('D:\tools\IPSART-cpu\bin');             % Linux: addpath('~/tools/IPSART-cpu/bin')
     savepath(fullfile(userpath, 'pathdef.m'));      % optional: persist without admin rights
     ```
3. Check that C++ acceleration is active:
   ```matlab
   info = ipsart.capabilities();
   info.cpu.installed    % true means C++ acceleration is ready!
   ```

**How to use it**: nothing to change! Once `info.cpu.installed` is `true`, all five accelerated functions use C++ automatically (`'auto'` mode). You can verify the active backend or compare MATLAB vs. C++ speed anytime:

```matlab
% Inspect which backend actually ran (returns 'cpu' when installed, else 'matlab')
[F, stats] = ipsart.polsar.refinedLee(T, 6);
disp(stats.backend);

% Explicitly force pure MATLAB vs. C++ if you want to benchmark or compare
F_matlab = ipsart.polsar.refinedLee(T, 6, 'matlab');
F_cpp    = ipsart.polsar.refinedLee(T, 6, 'cpu');
```

See [docs/native.md](docs/native.md) for tiling/memory tips and source-build instructions.

---

## 3. Quick Start Recipes

### Recipe A: Full-Pol SAR (Multilook → Refined Lee → Decomposition → Pauli RGB)

```matlab
% Replace with your own co-registered complex SLC arrays (hh, hv, vv)
rng(42);
hh = complex(randn(180, 240, 'single'), randn(180, 240, 'single'));
hv = complex(randn(180, 240, 'single'), randn(180, 240, 'single'));
vv = complex(randn(180, 240, 'single'), randn(180, 240, 'single'));

% 1. Form 3x3 covariance matrix C3, multilook 3x2, and convert to Pauli coherency T3
C = ipsart.polsar.fromChannels('C3', hh, hv, vv);
L = ipsart.sar.multilook(C, [3 2]);
T = L.transform();

% 2. Refined Lee speckle filtering (ENL = 3*2 = 6; uses C++ automatically if installed)
F = ipsart.polsar.refinedLee(T, 6);

% 3. Cloude-Pottier (H/alpha/A) and General 4-Component (G4U) decompositions
[H, alpha, A] = ipsart.polsar.cloudePottier(F);
[Ps, Pd, Pv, Ph] = ipsart.polsar.g4u(F);

% 4. Visualize Pauli RGB ('percentile' 2-98% stretch works best on real SAR scenes)
imagesc(ipsart.visualization.pauliRGB(F, 'percentile'));
axis image off;
```

> Already have **ENVI `.bin/.hdr`** files or a **PolSARpro `T3` folder**? See the ready-to-paste data loading recipes in [docs/polsar.md](docs/polsar.md#1-loading-your-data).

### Recipe B: Sentinel-1 Dual-Pol (`VV` / `VH`)

```matlab
% Pass your complex VV and VH channels and declare their channel order explicitly
C2 = ipsart.polsar.fromChannels('C2', vv, vh, {'VV', 'VH'});
C2 = ipsart.sar.multilook(C2, [4 1]);
F2 = ipsart.polsar.refinedLee(C2, 4);

% Dual-pol H/alpha and Mascolo et al. (2022) dual-pol model-based decomposition
[H, alpha, A] = ipsart.polsar.cloudePottier(F2);
[ms, mv, alphaModel, delta] = ipsart.experimental.dualPolModelBased(F2, 'V');
```

### Recipe C: Core InSAR (Registration → Interferogram → Phase Flattening → Filtering)

```matlab
% Replace ref and sec with your co-located reference and secondary complex SLCs
pts = ipsart.insar.controlPoints(ref, 24, 24);
[coarse, quality] = ipsart.insar.coarseOffsets(ref, sec, pts, 16, 6);
shifts = ipsart.insar.dftOffsets(ref, sec, pts, coarse, 16);
keep = ipsart.insar.inliers(shifts, quality);
model = ipsart.insar.fitOffsets(pts(keep, :), shifts(keep, :), 1);

secAligned = ipsart.insar.resample(sec, model, size(ref), 'sinc');
z = ipsart.insar.interferogram(ref, secAligned);
flat = ipsart.insar.removePhase(z, refPhase);          % scalar or HxW reference phase (rad)
gamma = ipsart.insar.coherence(ref, secAligned, [7 7], refPhase);
filtered = ipsart.insar.goldstein(flat, 0.5, 32, 3);
```

> Want to compute flat-earth / topographic `refPhase` and perpendicular baselines ($B_\perp, B_\parallel$) from ECEF orbits? See [docs/insar.md](docs/insar.md#4-orbit-interpolation-flat-earth-phase-and-baselines).

---

## 4. Capabilities & Roadmap

| Research Area | Status | Included Primitives |
|---|---|---|
| **Polarimetry** (`+polsar`, `+sar`, `+visualization`, `+experimental`) | **`v0.1.0`** | Packed Hermitian `C2–C4`/`T2–T4` objects, `multilook`, `lookNumber`, `labelPooling`, inspectable Refined Lee (`leeDirection`, `leeStatistics`, `leeWeight`, `refinedLee`), full- & dual-pol `cloudePottier`, `freemanDurden`, `yamaguchi`, `g4u`, `dualPolModelBased`, Wishart/$G^0$ `classify`, `PolBPT`, `pauliRGB`, `histStretch`, `hist2d` |
| **InSAR & Orbit Geometry** (`+insar`, `+geometry`, `+io`) | **`v0.1.0`** | `stackCreating`, `controlPoints`, `coarseOffsets`, `fineOffsets`, `dftOffsets`, `inliers`, `fitOffsets`, `resample` (linear & Hann-sinc), `interferogram`, `removePhase`, `coherence`, `goldstein`, ECEF `Orbit` (Hermite & Lagrange), `radarGrid`, `groundPoint` (with geodetic height), `radarCoordinates`, `baseline`, `referencePhase`, `samplePhase`/`fitPhase`/`evaluatePhase`, `readEnvi`/`writeEnvi` |
| **Atmospheric Correction** (`+atmosphere`) | `v0.2.0` | Stratified tropospheric phase–elevation regression, turbulent APS separation, phase-closure diagnostics |
| **SAR Imaging** (`+imaging`) | `v0.3.0` | Point-target echo synthesis, pulse compression, RDA/CSA/BP primitives, IRW/PSLR/ISLR metrics |

---

## 5. Frequently Asked Questions

- **Do I need the C++ `.zip` package to use IPSART?**
  No. The `.mltbx` toolbox alone gives you 100% of the functions with identical numerical behavior. Add the `.zip` only when you want faster multi-threaded execution on large images.
- **Do I need to install Vulkan or GPU drivers?**
  No. Vulkan support is an optional experimental backend for developers; normal research workflows only need `.mltbx` (and optionally the CPU `.zip`).
- **How do I load my own ENVI or PolSARpro data?**
  Use `ipsart.io.readEnvi('path/to/file.bin')` for ENVI rasters (`.hdr` is located automatically), or see the step-by-step PolSARpro `T3` loading script in [docs/polsar.md](docs/polsar.md#1-loading-your-data).
- **Where are the built-in runnable examples?**
  If you have a source checkout, run `addpath toolbox examples` and call `polsarExample()`, `insarExample()`, `geometryExample()`, or `accelerationExample()`.

---

## 6. Documentation

| Guide | What you will find |
|---|---|
| [**Polarimetry Guide**](docs/polsar.md) | Loading SLC / ENVI / PolSARpro data, full-pol & dual-pol recipes, parameter cheat sheet, and exact formulas |
| [**InSAR & Orbit Geometry Guide**](docs/insar.md) | `stackCreating`, subpixel registration, ECEF orbits (Hermite vs. Lagrange), flat-earth/DEM phase, baselines, filtering |
| [**C++ Acceleration Guide**](docs/native.md) | Step-by-step prebuilt CPU MEX setup, verification, memory tiling, and optional source builds |
| [**Validation & Benchmarks**](docs/validation.md) | *(Optional)* Reproducing ALOS-1 Rio Branco & Mount Etna accuracy benchmarks and custom real-scene tests |

---

## Citation & License

If IPSART helps your research, please cite Yinghao Hu, *IPSART* (recording `ipsart.version()`). Ready-to-use metadata is in [CITATION.cff](CITATION.cff) and [docs/IPSART.bib](docs/IPSART.bib).

Released under the [MIT License](LICENSE). See [THIRD_PARTY.md](THIRD_PARTY.md) for third-party notices. *(Legacy `v0.01` global functions remain preserved under tag `v0.01`; see [CHANGELOG.md](CHANGELOG.md).)*
