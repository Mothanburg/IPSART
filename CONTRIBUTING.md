# Contributing to IPSART

Contributions—bug fixes, numerical tests, documentation improvements, and well-cited SAR primitives—are welcome.

## Development Setup

- **MATLAB**: R2024b or newer (base MATLAB only—do not introduce dependencies on Statistics, Image, Signal, or Parallel Computing Toolboxes).
- **Octave** (optional cross-language check): GNU Octave 8.4+ (`validateattributes`/`assert` instead of MATLAB `arguments` blocks so `toolbox/+ipsart` stays Octave-compatible).
- **Native C++20** (optional): CMake 3.24+, Eigen 3.3+, and GCC 12/13 or MSVC 2022. See [docs/native.md](docs/native.md) for Vulkan build prerequisites.

From the repository root, add only `toolbox` to your source path when developing.

## Code Style & Formatting

IPSART enforces consistent formatting across all three languages:

- **Classes**: `PascalCase` (`Matrix`, `C3`, `Orbit`, `PolBPT`)
- **Functions, methods, properties**: `lowerCamelCase` (`refinedLee`, `stackCreating`, `lookNumber`)
- **Config files**: `.editorconfig`, `.clang-format` (C++20 LLVM), `.gersemirc` (CMake), and `miss_hit.cfg` (MATLAB)

Run the unified formatter before committing:

```sh
./scripts/format.sh          # format C++, CMake, and MATLAB in-place
./scripts/format.sh --check  # verify formatting without modifying files
```

Tools used: `clang-format`, `gersemi`, and `mh_style` (`pip install miss_hit` or `uv tool install miss-hit`).

## Running Tests

```matlab
% Portable MATLAB regression suite (writes JUnit XML under build/)
buildtool test

% Build and test CPU MEX locally
buildtool cpu
```

```sh
# Cross-language Octave check
octave --quiet --eval "addpath toolbox tests examples; regression"

# Standalone C++20 core tests (no MATLAB required)
cmake -S . -B build/core -DCMAKE_BUILD_TYPE=Release
cmake --build build/core --parallel
ctest --test-dir build/core --output-on-failure

# Release metadata consistency check
python3 scripts/release.py
```

## Pull Request Guidelines

- Include a small, deterministic test case with physical units, an independent analytical or numerical reference, and a justified tolerance.
- For backend or acceleration changes, test both `single` and `double` precisions against the portable MATLAB reference.
- Document equations, sign conventions, and assumptions in `docs/`, and add bibliographic entries to [docs/IPSART.bib](docs/IPSART.bib).
- Keep SAR imagery, build directories, compiled binaries, and credentials out of Git.

## Release Checklist

1. Update the version string in `toolbox/+ipsart/version.m`, run `python3 scripts/release.py --sync`, and update [CHANGELOG.md](CHANGELOG.md).
2. Confirm CI passes across Linux and Windows (MATLAB R2024b portable + CPU MEX + `installTest`) and review [docs/validation.md](docs/validation.md).
3. Push a matching non-development tag (`vX.Y.Z`) to trigger GitHub Release with verified `SHA256SUMS`. Submit only the portable `.mltbx` package to MATLAB File Exchange.
4. Once archived by Zenodo, record the version DOI in [CITATION.cff](CITATION.cff), [docs/IPSART.bib](docs/IPSART.bib), and [README.md](README.md).
