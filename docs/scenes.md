# Public scene validation

Both experiments were run with GNU Octave on Linux, using the portable MATLAB code, double arithmetic, Python 3.12, h5py 3.16.0 and NumPy 2.5.5. Reproduce from the source root with those Python dependencies installed. The preparation script verifies both SHA256 values before extraction. It writes little-endian arrays only under the ignored build directory.

```sh
mkdir -p build
curl -fL https://raw.githubusercontent.com/isce-framework/isce3/eb8eaf6e1b7716e00f4b0038ce9535a8d776bcbb/tests/data/faraday_rot/pol_rad_calib_rslc_Rio_Branco_ALPSRP025826990.h5 -o build/pol.h5
curl -fL https://raw.githubusercontent.com/ManonDls/KFTS-InSAR/e18fa84cd16992db5e157d4312cca3295223f1f5/testdata/Etna_sample.h5 -o build/etna.h5
python3 experiments/prepare.py
```

In MATLAB or Octave, run `addpath toolbox experiments` and `result = publicScenes()`.

## Rio Branco polarimetry

The [ISCE3 ALOS RSLC fixture](https://github.com/isce-framework/isce3/tree/eb8eaf6e1b7716e00f4b0038ce9535a8d776bcbb/tests/data/faraday_rot) identifies ALPSRP025826990, 2006-07-20. Read frequency A HH, HV, VH and VV from one-based rows 601–696 and columns 151–246 in the stored raster. Retain its supplied calibration. Combine the cross-pol channels symmetrically and average 4 × 4 outer products. The reference forms Pauli vectors directly in NumPy and uses Hermitian eigenvalues of 576 block Gram matrices. IPSART forms C3, multilooks, transforms and computes H and G4U powers.

| Quantity | Observed |
|---|---:|
| Mean entropy | 0.7071930144 |
| Maximum absolute entropy discrepancy | 1.22e−15 |
| Maximum span discrepancy divided by peak span | 5.43e−16 |
| Maximum G4U sum residual divided by peak span | 2.17e−16 |

The G4U sum measures conservation. Individual components are checked separately against analytic cases from [Fig. 3.37](https://doi.org/10.1007/978-3-030-56504-6_3) in `tests/decompositionChecks.m`.

## Etna interferometry

Use all 400 pixels of unwrapped interferograms 1, 2 and 6 in the [KFTS-InSAR Etna sample](https://github.com/ManonDls/KFTS-InSAR/tree/e18fa84cd16992db5e157d4312cca3295223f1f5/testdata). The acquisition dates are 2003-01-22, 2003-02-26 and 2003-05-07. The Jmat rows confirm AB + BC = AC. Interpret displacements in mm following the [example configuration](https://github.com/ManonDls/KFTS-InSAR/blob/e18fa84cd16992db5e157d4312cca3295223f1f5/configs/config_Etna.ini) and assume 56 mm wavelength for phase conversion. The sample has no explicit wavelength field.

Form unit phasors from AC and AB, multiply AC by conjugate AB, then remove BC. The wrapped closure RMS was **0.240602 rad** versus ideal zero. The maximum angular discrepancy against NumPy's independently wrapped scalar difference was **2.64e−16 rad**. This checks phase arithmetic on processed observations. Registration and orbit accuracy on raw repeat-pass SLCs require a [separate fixture](validation.md).
