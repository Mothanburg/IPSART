# C++ Acceleration Guide

IPSART works out of the box in pure Base MATLAB with zero compiled binaries. For large SAR scenes, installing the prebuilt **C++20/OpenMP CPU extension** speeds up the heaviest per-pixel operations while guaranteeing numerical agreement with MATLAB—**no C++ compiler and no code changes required**.

---

## Part 1: For Researchers (Prebuilt Binary, No Compiler Needed)

### Which Functions Get Accelerated?

| Function | Accelerated? | Default Behavior |
|---|---|---|
| `ipsart.sar.multilook` | **Yes (C++ OpenMP)** | Automatically uses C++ when installed |
| `ipsart.polsar.refinedLee` | **Yes (C++ OpenMP)** | Automatically uses C++ when installed |
| `ipsart.polsar.cloudePottier` | **Yes (C++ OpenMP)** | Automatically uses C++ when installed |
| `ipsart.polsar.yamaguchi` | **Yes (C++ OpenMP)** | Automatically uses C++ when installed |
| `ipsart.polsar.g4u` | **Yes (C++ OpenMP)** | Automatically uses C++ when installed |
| All other functions (`+insar`, `+geometry`, `+io`, etc.) | Pure MATLAB | Already fast vectorized MATLAB |

### Step-by-Step Setup (Windows & Linux)

1. Make sure you already installed the main toolbox (`IPSART-<version>.mltbx` from [GitHub Releases](https://github.com/Mothanburg/IPSART/releases)).
2. From the same Release page, download the CPU archive matching your OS:
   - **Windows (64-bit)**: `IPSART-<version>-win64.zip`
   - **Linux (x86-64)**: `IPSART-<version>-glnxa64.zip`
3. Unzip it into a permanent folder (for example `D:\tools\IPSART-cpu` on Windows or `~/tools/IPSART-cpu` on Linux). Inside you will find a `bin` folder containing `ipsart_cpu.mexw64` (Windows) or `ipsart_cpu.mexa64` (Linux).
4. Add that `bin` folder to your MATLAB path:
   - **MATLAB GUI (recommended)**: click **Home → Set Path → Add Folder…**, select the unzipped `bin` folder, and click **Save**.
   - **Command Window** *(replace the path with your actual unzipped folder)*:
     ```matlab
     addpath('D:\tools\IPSART-cpu\bin');             % Linux: addpath('~/tools/IPSART-cpu/bin')
     savepath(fullfile(userpath, 'pathdef.m'));      % optional: persist without admin rights (or add to startup.m)
     ```
5. Verify in MATLAB:
   ```matlab
   info = ipsart.capabilities();
   disp(info.cpu.installed)          % true = C++ MEX found
   disp(info.cpu.single.available)   % true = single precision works
   disp(info.cpu.double.available)   % true = double precision works
   ```

*(Optional: if you want to verify download integrity, compare against `SHA256SUMS` using `sha256sum --check SHA256SUMS` on Linux or `Get-FileHash` in PowerShell on Windows.)*

### Confirming C++ Speedup & Controlling Backends

Once `info.cpu.installed` is `true`, **keep writing your MATLAB code normally**—all five accelerated functions default to `'auto'`, which picks C++ automatically.

You can check which backend ran and measure your speedup on a test patch:

```matlab
rng(42);
slc = @() complex(randn(512, 512, 'single'), randn(512, 512, 'single'));
T = ipsart.polsar.fromChannels('T3', slc(), slc(), slc());

tic; F_mat = ipsart.polsar.refinedLee(T, 6, 'matlab'); t_mat = toc;
tic; [F_cpp, stats] = ipsart.polsar.refinedLee(T, 6);  t_cpp = toc;

fprintf('Backend: %s | MATLAB: %.3fs | C++: %.3fs | Speedup: %.1fx | Max diff: %.2e\n', ...
    stats.backend, t_mat, t_cpp, t_mat / t_cpp, max(abs(F_cpp.planes(:) - F_mat.planes(:))));
```

#### Useful Optional Arguments

- **Force a specific backend**: pass `'matlab'` or `'cpu'` explicitly:
  - `ipsart.polsar.refinedLee(T, 6, 'cpu')`
  - `ipsart.polsar.cloudePottier(T, 'matlab')`
  - `ipsart.polsar.g4u(T, 'cpu')`
- **Reduce RAM on very large scenes (`tile`)**: `multilook` and `refinedLee` process images in square tiles (default `tile = 512` pixels). If you work on huge scenes with limited memory, pass a smaller tile size such as `256`:
  ```matlab
  F = ipsart.polsar.refinedLee(T, 6, 'auto', 256);
  ```

### Common Questions

- **What about macOS?** Install `IPSART-<version>.mltbx` directly—every function works in pure MATLAB. Prebuilt CPU `.zip` packages are currently built for Windows x64 and Linux x64; macOS users who want C++ acceleration can build from source below.
- **Do I need Vulkan or a GPU?** No. Vulkan is an optional experimental backend for developers and is not shipped in release archives.
- **What is `benchmarkIPSART`?** It is an optional helper in `benchmarks/` (from a source checkout) that benchmarks whichever backends are installed (`matlab`, `cpu`, and optionally `vulkan`), checks numerical agreement (`5e-5` for `single`, `1e-10` for `double`), and caches session choices in `ipsart.internal.profile` (clear with `clear ipsart.internal.profile`). You do **not** need to run it to use C++ acceleration.

---

## Building from Source (Advanced)

The section below is only needed if you are developing IPSART, compiling on macOS, or experimenting with the optional Vulkan GPU backend.

### Prerequisites

- CMake 3.24+
- Eigen 3.3+ (tested through Eigen 5.x; set `CMAKE_PREFIX_PATH` if installed in a custom directory)
- C++20 compiler: GCC 12/13 (Linux), Clang (macOS), or MSVC 2022 (Windows); OpenMP is optional (`-DIPSART_OPENMP=OFF` to disable)
- *Experimental Vulkan only*: Vulkan SDK headers (`Vulkan-Hpp`), Vulkan loader, and `glslangValidator`

### Standalone C++20 Core Tests (No MATLAB Required)

```sh
cmake -S . -B build/core -DCMAKE_BUILD_TYPE=Release
cmake --build build/core --config Release --parallel
ctest --test-dir build/core -C Release --output-on-failure
```

Add `-DIPSART_VULKAN=ON` to compile the embedded FP32/FP64 SPIR-V shaders and run the Vulkan CTest target.

### Building MEX Modules from MATLAB

From the repository root:

```matlab
buildtool cpu      % builds ipsart_cpu, runs CTest + MATLAB differential suite
buildtool vulkan   % builds both ipsart_cpu and experimental ipsart_vulkan
```

Compiled MEX binaries are installed under `build/cpu/install/bin` (or `build/vulkan/install/bin`).

- On Linux, `native/tests/check-linkage.sh` verifies GLIBCXX/CXXABI compatibility against MATLAB's bundled `libstdc++.so.6` and confirms that `ipsart_cpu` has no Vulkan dependency.
- `ipsart_vulkan` registers a `mexAtExit` callback to release Vulkan resources cleanly on `clear ipsart_vulkan` or MATLAB exit. In `'auto'` calibration via `benchmarkIPSART`, Vulkan is promoted only when a **physical** GPU passes numerical checks and beats CPU by at least $1.5\times$; FP64 requires `shaderFloat64` (no silent downgrade to FP32).

### Packaging & Hardware GPU Validation

- **Create release archives**: `buildtool package nativePackage` writes `dist/IPSART-<version>.mltbx` (portable MATLAB only, no MEX) and `dist/IPSART-<version>-<arch>.zip` (CPU MEX + notices).
- **Clean-session install test**: from a fresh MATLAB session without IPSART on the path, run `buildtool installTest`.
- **CI split**: GitHub Actions release gating verifies Linux and Windows x64 on MATLAB R2024b (`portable` + `cpu` + `installTest`). Compatibility with `latest` MATLAB and software Vulkan runs in a separate non-blocking job.
- **Physical GPU benchmark**: `.github/workflows/gpu.yml` targets self-hosted `ipsart-gpu` runners and runs `benchmarks/gpuExperiment.m`.
