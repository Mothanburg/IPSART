# Working on IPSART

IPSART is a research-first MATLAB + C++20 MEX SAR library focused on transparent, inspectable primitives for polarimetry, interferometric registration, flat-earth/orbit geometry, and planned atmospheric correction and SAR imaging modules. It is not an end-to-end ESA SNAP replacement.

## Coding & Scientific Conventions

- Read `README.md` and the relevant guide in `docs/` before changing numerical behavior.
- Keep `toolbox/+ipsart` strictly Base MATLAB (R2024b+) with **zero specialist toolbox dependencies** (no `prctile`, no Image/Signal/Statistics/Parallel Toolboxes) and **GNU Octave compatible** (use `validateattributes`/`assert` rather than MATLAB `arguments` blocks).
- Naming: **Classes use `PascalCase`** (`Matrix`, `C3`, `T3`, `Orbit`, `PolBPT`); **functions, methods, and properties use `lowerCamelCase`** (`refinedLee`, `stackCreating`, `lookNumber`, `dualPolModelBased`).
- Keep all tests outside `toolbox/+ipsart`, and keep `native/core`, `native/cpu`, and `native/vulkan` free of MATLAB headers.
- Do not commit generated binaries, build directories, or user SAR scenes.

## Formatting & Verification

- Format check (C++20 via `.clang-format`, CMake via `.gersemirc`, MATLAB via `miss_hit.cfg`):
  `./scripts/format.sh --check` (omit `--check` to fix in-place).
- MATLAB regression suite (repo root, only `toolbox` on source path): `buildtool test` (and `buildtool cpu` / `buildtool vulkan` for native targets).
- Octave cross-language check: `octave --quiet --eval "addpath toolbox tests examples; regression"`.
- Standalone C++20 core & optional Vulkan checks:
  `cmake -S . -B build/core -DCMAKE_BUILD_TYPE=Release && cmake --build build/core --parallel && ctest --test-dir build/core --output-on-failure`
- Release metadata check: `python3 scripts/release.py`.
