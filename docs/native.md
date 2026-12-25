# Native Acceleration & Packaging

IPSART runs anywhere on Base MATLAB with zero compiled binaries. For large scenes, optional C++20/OpenMP CPU MEX modules (and an experimental Vulkan compute backend) accelerate the heaviest per-pixel kernels while guaranteeing differential agreement with the MATLAB reference.

## Installing a Prebuilt CPU Extension

Release archives on GitHub publish the portable MATLAB toolbox (`.mltbx`) separately from platform-specific CPU MEX archives (`glnxa64` for Linux x86-64, `win64` for Windows x86-64):

1. Verify downloads with `sha256sum --check SHA256SUMS`.
2. Install `IPSART-<version>.mltbx` once in MATLAB.
3. Extract `IPSART-<version>-<arch>.zip` and add its `bin` folder to your MATLAB path:
   ```matlab
   addpath(fullfile(extensionFolder, 'bin'));
   disp(ipsart.capabilities());
   ```

Once `ipsart_cpu` is on the path, default `'auto'` mode uses it automatically—no calibration step is required.

## Backend Selection & Calibration

| Function | Supported Backends | Default |
|---|---|---|
| `ipsart.sar.multilook`, `ipsart.polsar.refinedLee` | `'auto'`, `'matlab'`, `'cpu'`, `'vulkan'` | `'auto'` |
| `ipsart.polsar.cloudePottier`, `yamaguchi`, `g4u` | `'auto'`, `'matlab'`, `'cpu'` | `'auto'` |

- **`'auto'` behavior**: defaults to `'cpu'` whenever `ipsart_cpu` is installed, and falls back transparently to portable `'matlab'` otherwise.
- **Session benchmarking (`benchmarkIPSART`)**: warms and times whichever backends are installed (`matlab`, `cpu`, and optionally `vulkan`), checks relative max error against MATLAB (`5e-5` for `single`, `1e-10` for `double`), and caches the winning backend in `ipsart.internal.profile` keyed by `(op, precision, planes, sizeBucket, tile)`.
- **Vulkan promotion rule**: Vulkan is selected automatically only if a **physical** GPU passes numerical validation and achieves at least $1.5\times$ end-to-end speedup over the fastest CPU path. Clear cached choices with `clear ipsart.internal.profile`.
- **Precision & tiling**: explicit backend requests error if unavailable; Vulkan `double` requires `shaderFloat64` (no silent precision downgrade). Tiles default to `512 × 512` input pixels (with a 3-pixel halo for Refined Lee); `refinedLee` accepts any positive real ENL on all backends.

```matlab
rng(42);
x = rand(256, 256, 'single');
C = ipsart.polsar.fromChannels('C3', x, 1i * rand(size(x), 'single'), rand(size(x), 'single'));
report = benchmarkIPSART(C, 5, 512);
[filtered, stats] = ipsart.polsar.refinedLee(C, 4.5, 'auto', 512);
```

## Building from Source

### Prerequisites
- CMake 3.24+
- Eigen 3.3+ (CMake package; set `CMAKE_PREFIX_PATH` if non-standard)
- GCC 12/13 (Linux x86-64) or MSVC 2022 (Windows x86-64); OpenMP optional (`-DIPSART_OPENMP=OFF` to disable)
- *Experimental Vulkan only*: Vulkan SDK headers (`Vulkan-Hpp`), loader, and `glslangValidator` (CMake compiles embedded FP32 and FP64 SPIR-V)

### Standalone C++20 Core Tests (No MATLAB Required)

```sh
cmake -S . -B build/core -DCMAKE_BUILD_TYPE=Release
cmake --build build/core --config Release --parallel
ctest --test-dir build/core -C Release --output-on-failure
```

Add `-DIPSART_VULKAN=ON` to include the experimental Vulkan shader compilation and CTest target.

### Building MEX Modules in MATLAB

From the repository root:

```matlab
buildtool cpu      % builds, installs to build/cpu/install/bin, runs CTest + MATLAB differential suite
buildtool vulkan   % builds both CPU and experimental Vulkan MEX modules
```

On Linux, `native/tests/check-linkage.sh` automatically verifies GLIBCXX/CXXABI compatibility against MATLAB's bundled `libstdc++.so.6` and confirms that `ipsart_cpu` has no Vulkan dependency. The Vulkan MEX registers a `mexAtExit` callback to release Vulkan resources cleanly on `clear ipsart_vulkan` or MATLAB exit.

## Packaging & Hardware GPU Validation

- **Create archives**: run `buildtool package nativePackage` to produce `dist/IPSART-<version>.mltbx` (portable MATLAB only, excluding MEX) and `dist/IPSART-<version>-<arch>.zip` (CPU MEX + license notices).
- **Clean-session install test**: from a fresh MATLAB session without IPSART on the path, run `buildtool installTest` to install, test, and uninstall both archives.
- **CI split**: GitHub Actions release gating checks Linux and Windows x64 on MATLAB R2024b (`portable` + `cpu`). Compatibility with `latest` MATLAB and software Vulkan runs in a separate non-blocking job.
- **Physical GPU benchmark**: `.github/workflows/gpu.yml` targets self-hosted `ipsart-gpu` runners and runs `benchmarks/gpuExperiment.m` across `C2`–`C4` at sizes `256`, `1024`, and `2048` (`gpuExperiment([64 256], 2, false)` for local software smoke checks).
