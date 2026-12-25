# Validation & Real-Scene Benchmarks

> **Note for everyday users**: You do **not** need to run anything on this page to use IPSART. This guide is for researchers and reviewers who want to inspect IPSART's numerical accuracy limits, reproduce the independent ALOS-1 / Mount Etna benchmarks, or run validation against their own SAR dataset.

IPSART validates numerical behavior across four layers—from exact algebraic invariants to independent public SAR datasets:

| Layer | What is Checked |
|---|---|
| **Mathematical invariants** | Hermitian/unitary round trips, span conservation, pure scattering targets, rank-deficient entropy, zero powers, exact geodetic height & baseline topographic sensitivity |
| **Synthetic accuracy** | Local Lagrange vs. Hermite orbits, degree-5 reference phase fit, subpixel DFT registration, Hann-windowed sinc interpolation, Goldstein overlap-add, ENVI round trips, `stackCreating` |
| **Differential cross-backend** | `single` and `double` precisions across `C2`–`C4`, uneven tiles, Lee halo seams, and non-integer ENL comparing MATLAB, C++20 CPU, and Vulkan |
| **Real acquisitions** | Public ALOS-1 & Etna fixtures (`experiments/publicScenes.m`) plus optional user-supplied repeat-pass SLC fixtures (`IPSART_SCENE`) |

From a source checkout, run the full portable test suite via `buildtool test` (MATLAB) or `octave --quiet --eval "addpath toolbox tests examples; regression"`.

### Deterministic Synthetic Accuracy Benchmarks

| Check | Observed | Limit |
|---|---:|---:|
| Subpixel DFT registration RMSE (band-limited $128 \times 128$, $49 \times 49$ chips, 3 shifts) | `0.0129 px` | `< 0.05 px` |
| Hann-windowed sinc (half-width 8) max relative amplitude error | `1.67e-4` | `< 2.0e-3` |
| Hann-windowed sinc (half-width 8) max phase error | `8.36e-5 rad` | `< 2.0e-3 rad` |
| Degree-5 reference phase fit held-out max error (56 train / 12 test) | `1.07e-7 rad` | `< 1.0e-2 rad` |

## Public Scenes

Two small public SAR fixtures verify polarimetric decomposition and interferometric phase arithmetic against independent NumPy calculations. Scene files are not redistributed with IPSART; `experiments/prepare.py` checks SHA256 digests before extracting temporary arrays under `build/`.

### Reproduce Locally

Requires Python 3.10+ with `numpy` and `h5py`:

```sh
mkdir -p build
curl -fL https://raw.githubusercontent.com/isce-framework/isce3/eb8eaf6e1b7716e00f4b0038ce9535a8d776bcbb/tests/data/faraday_rot/pol_rad_calib_rslc_Rio_Branco_ALPSRP025826990.h5 -o build/pol.h5
curl -fL https://raw.githubusercontent.com/ManonDls/KFTS-InSAR/e18fa84cd16992db5e157d4312cca3295223f1f5/testdata/Etna_sample.h5 -o build/etna.h5
python3 experiments/prepare.py
```

Then run in MATLAB or Octave:

```matlab
addpath toolbox experiments
result = publicScenes();
```

### 1. Rio Branco ALOS-1 Polarimetry

Uses frequency-A `HH`, `HV`, `VH`, `VV` (rows `601–696`, cols `151–246`) from the [ISCE3 ALOS-1 fixture](https://github.com/isce-framework/isce3/tree/eb8eaf6e1b7716e00f4b0038ce9535a8d776bcbb/tests/data/faraday_rot) (`ALPSRP025826990`, 2006-07-20) with $4 \times 4$ multilooking. IPSART (`C3` $\to$ `multilook` $\to$ `cloudePottier` / `g4u`) is compared against direct NumPy Pauli Gram-matrix eigenvalues:

| Metric | Observed |
|---|---:|
| Mean polarimetric entropy $H$ | `0.7071930144` |
| Max $|H_{\text{IPSART}} - H_{\text{NumPy}}|$ | `1.22e-15` |
| Max relative span discrepancy | `5.43e-16` |
| Max relative G4U power-conservation residual | `2.17e-16` |

### 2. Mount Etna Interferometric Phase Closure

Uses all 400 pixels of unwrapped interferograms `1`, `2`, and `6` (acquisitions 2003-01-22, 2003-02-26, 2003-05-07; triangle `AB + BC = AC`) from the [KFTS-InSAR Etna fixture](https://github.com/ManonDls/KFTS-InSAR/tree/e18fa84cd16992db5e157d4312cca3295223f1f5/testdata) converted to radians with $\lambda = 56\text{ mm}$. Forming unit phasors and evaluating `removePhase(interferogram(AC, AB), BC)` yields wrapped closure RMS **`0.240602 rad`** with maximum angular discrepancy **`2.64e-16 rad`** against NumPy.

## Custom Repeat-Pass Scene Fixture (`realScene`)

To exercise polarimetry, registration, orbit positioning, flat-earth removal, filtering, and coherence on your own calibrated data, set `IPSART_SCENE` to a MAT file (or call `result = realScene(file)` with `toolbox` and `tests` on the path) containing:

| Variables | Contract |
|---|---|
| `hh`, `hv`, `vv` | Equal-size complex reciprocal channels ($\ge 3 \times 3$) |
| `ref`, `sec` | Finite complex SLC chips with textured overlap ($\ge 128 \times 128$, residual shifts within $\pm 8\text{ px}$) |
| `rows`, `cols` | 1-based reference index vectors defining an interior geometry ROI |
| `t1, p1, v1`, `t2, p2, v2` | Double ECEF orbit epochs (s), $N \times 3$ positions (m), and velocities (m/s) |
| `t0, prf, nearRange, fs, lambda` | First-line epoch on `t1` (s), PRF (Hz), near slant range (m), range sampling rate (Hz), wavelength (m) |
| `seed` | $1 \times 3$ double ECEF initial ground point (m) on the correct look side |

When `IPSART_SCENE` is unset, `testUserScene` is skipped automatically.
