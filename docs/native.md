# Optional native acceleration

The portable toolbox runs without native modules. For a release ZIP, install the portable toolbox once, extract the matching `glnxa64` or `win64` extension and use `addpath(fullfile(extensionFolder,'bin'))`. The CPU MEX loads independently. Vulkan requires a working loader, a compute device and coherent host-visible storage. Keep any required compiler runtimes available.

## Build from source

Use CMake 3.24+, Eigen 3.3+ with its CMake package, and MSVC 2022 or GCC 12/13 on x86-64. Set `CMAKE_PREFIX_PATH` if Eigen is outside the normal search path. Choose the compiler before configuring a fresh build directory. OpenMP is optional. The GPU target also requires Vulkan headers including Vulkan-Hpp, the loader and glslangValidator from the Vulkan SDK. CMake embeds compiled SPIR-V for both precisions.

```sh
cmake -S . -B build/core -DCMAKE_BUILD_TYPE=Release -DIPSART_VULKAN=ON
cmake --build build/core --config Release --parallel
ctest --test-dir build/core -C Release --output-on-failure
```

Omit `-DIPSART_VULKAN=ON` for CPU alone. Use `-DIPSART_OPENMP=OFF` to disable OpenMP. No MATLAB headers are needed for these tests. The [CMake MATLAB module](https://cmake.org/cmake/help/latest/module/FindMatlab.html) builds separate C++20 adapters with the interleaved API. From the source root, run these MATLAB commands as needed.

```matlab
buildtool cpu
buildtool vulkan
addpath toolbox build/vulkan/install/bin benchmarks
```

The first task builds under `build/cpu` and the second under `build/vulkan`. Each installs to its own `install/bin`, runs CTest and loads the MEX modules for differential tests. On Linux the build also compares required GLIBCXX and CXXABI versions against the shipped or system runtime and inspects CPU dependencies. Windows CI compiles Vulkan on hosted runners. Run the physical GPU workflow for hardware execution.

## Choosing a backend

`ipsart.sar.multilook(x,[2 2],backend,tile)` and `ipsart.polsar.refinedLee(C,4,backend,tile)` accept `'matlab'`, `'cpu'`, `'vulkan'` or `'auto'`. Other scientific steps run in MATLAB. Explicit requests fail if unavailable. Double precision requires shaderFloat64. No automatic precision conversion occurs. Tiles default to 512 input pixels per side, aligned to whole look blocks. Lee tiles include a three-pixel halo discarded after filtering. Full input and output remain in host memory.

```matlab
rng(42)
x = rand(256,256,'single');
C = ipsart.polsar.fromChannels('C3',x,1i*rand(size(x),'single'),rand(size(x),'single'));
report = benchmarkIPSART(C,5,512);
[filtered,stats] = ipsart.polsar.refinedLee(C,4,'auto',512);
```

The benchmark needs both MEX modules. It warms each implementation, uses median full call time including packing, transfers and output construction, and compares against MATLAB. Relative error is maximum absolute difference divided by maximum absolute reference value, floored at realmin. Limits are 5e−5 for single and 1e−10 for double. Automatic choice starts with MATLAB. After calibration, it uses the fastest numerically valid CPU path unless validated Vulkan achieves at least 1.5× that speed. Decisions last for this session, keyed by operation, precision, packed shape, parameters and tile size. Recalibrate after device or software changes. Use `clear ipsart.internal.profile` to reset.

Transfer timing covers host mapping, copies and unmapping. The shader reads and writes these buffers directly. Device bytes count peak simultaneous Vulkan buffer allocations, which may be shared memory. Host figures count input/output array payload and largest tile pair separately. They exclude interpreter, allocator and driver overhead. For process peaks, profile the host alongside the benchmark. Device traffic during execution is included in wall time.

## Distribution

Use `buildtool package` to create `dist/IPSART-0.1.0.mltbx` with [ToolboxOptions](https://www.mathworks.com/help/matlab/ref/matlab.addons.toolbox.toolboxoptions.html). This is the source-only File Exchange artifact. Use `buildtool nativePackage` after the Vulkan build to create the platform extension. The GitHub workflow publishes the three R2024b artifacts on a v0.1.0 tag push after CI passes. Review hardware and real-scene results before tagging. Submit only the portable archive to File Exchange. Add a Zenodo DOI to the citation files once a record has been issued.
