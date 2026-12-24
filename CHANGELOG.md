# Changelog

## 0.1.0-dev

- Moved the global MATLAB API into `+ipsart`, introduced packed Hermitian value objects and replaced the former native bridge with separate CPU and experimental Vulkan modules.
- Added ordered dual-pol metadata, inspectable Lee direction and statistics, CPU decomposition paths, local DFT registration, windowed sinc interpolation and sampled phase fitting.
- Added independent platform tests, precision thresholds, real-scene comparisons, package installation checks and release checksums.

The historical `v0.01` tag keeps the old API. Start a new MATLAB session and add only `toolbox` for the new API. See [baseline audit](docs/audit.md) before comparing numerical outputs across versions.
