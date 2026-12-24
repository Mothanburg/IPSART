# IPSART

[简体中文](README.zh-CN.md) · [Changes](CHANGELOG.md) · [Contributing](CONTRIBUTING.md)

This checkout is a development version. Use `ipsart.version()` for the exact identifier and `ipsart.capabilities()` for installed modules, selected device and precision probes.

Interferometric and Polarimetric Synthetic Aperture Radar Tools for MATLAB R2024b and newer. Bring calibrated channels, acquisition parameters and orbit samples. Every processing step returns a value you can inspect or replace.

## Start with MATLAB

The portable implementation uses base MATLAB. No specialist toolbox or parallel pool is required. From a source checkout, add only `toolbox` to the path. The new API replaces the global functions and startup script.

```matlab
addpath toolbox
rng(42)
slc = @() complex(randn(90,120),randn(90,120));
C = ipsart.polsar.fromChannels('C3',slc(),slc(),slc());
L = ipsart.sar.multilook(C,[3 2]);
T = L.transform();
F = ipsart.polsar.refinedLee(T,6);
[H,alpha,A] = ipsart.polsar.cloudePottier(F);
[surface,dbl,volume] = ipsart.polsar.freemanDurden(F);
[ys,yd,yv,yh] = ipsart.polsar.yamaguchi(F);
[gs,gd,gv,gh] = ipsart.polsar.g4u(F);
image(ipsart.visualization.pauliRGB(F))
axis image
```

Read a complex ENVI raster with `[slc,header] = ipsart.io.readEnvi(file)`. The reader accepts BSQ, BIL and BIP with numeric byte order. It checks appended and replacement header names. Use `ipsart.io.writeEnvi(file,cat(3,H,alpha,A))` to write a little-endian BSQ raster and an appended `.hdr`. This overwrites both paths and writes sample metadata only. Preserve georeferencing separately.

- [Polarimetry, equations and examples](docs/polsar.md)
- [Registration, geometry, phase and coherence](docs/insar.md)
- [Native builds, calibration and packaging](docs/native.md)
- [Validation and real-scene experiment](docs/validation.md)
- [Baseline audit](docs/audit.md) and [中文入门](docs/zh.md)

Run `buildtool test` from MATLAB in the repository root. Windows and Linux x86-64 are the native build targets. Vulkan remains experimental. Use the portable implementation on other platforms.

## Reproduce a workflow

Each function generates its own data. From a source checkout run any of the examples after adding the two folders.

```matlab
addpath toolbox examples
pol = polsarExample();
pair = insarExample();
fit = geometryExample();
timing = accelerationExample();
```

The [public scene experiments](docs/scenes.md) compare Rio Branco polarimetric entropy and Etna interferometric phase closure against independent calculations. See the [third-party notices](THIRD_PARTY.md) before distribution.

## Citation

Cite Yinghao Hu, *IPSART*, with the version returned by `ipsart.version()`. See [CITATION.cff](CITATION.cff) and [BibTeX](docs/IPSART.bib). [MIT license](LICENSE).
