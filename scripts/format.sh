#!/usr/bin/env bash
# Format or check C++, CMake and MATLAB sources across IPSART.
# Usage:
#   ./scripts/format.sh          # format files in-place
#   ./scripts/format.sh --check  # verify formatting without modifying files
set -euo pipefail

mode="fix"
if [[ "${1:-}" == "--check" ]]; then
    mode="check"
elif [[ -n "${1:-}" ]]; then
    echo "Usage: $0 [--check]" >&2
    exit 2
fi

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$repo_root"

cpp_files=(
    native/core/compute.hpp
    native/cpu/compute.cpp
    native/cpu/decompose.cpp
    native/mex/entry.cpp
    native/vulkan/compute.cpp
    native/tests/check.cpp
)

matlab_targets=(
    buildfile.m
    toolbox
    tests
    examples
    benchmarks
    experiments
)

find_tool() {
    local name=$1
    if command -v "$name" >/dev/null 2>&1; then
        command -v "$name"
        return 0
    fi
    for candidate in \
        "$HOME/.local/bin/$name" \
        "$HOME/.local/share/uv/tools/miss-hit/bin/$name"; do
        if [[ -x "$candidate" ]]; then
            echo "$candidate"
            return 0
        fi
    done
    return 1
}

status=0

# 1. C++20 (clang-format)
if cf=$(find_tool clang-format); then
    if [[ "$mode" == "check" ]]; then
        "$cf" --dry-run --Werror "${cpp_files[@]}" || status=1
    else
        "$cf" -i "${cpp_files[@]}"
    fi
else
    echo "Warning: clang-format not found; skipping C++ formatting." >&2
fi

# 2. CMake (gersemi)
if gs=$(find_tool gersemi); then
    if [[ "$mode" == "check" ]]; then
        "$gs" --check CMakeLists.txt || status=1
    else
        "$gs" -i CMakeLists.txt
    fi
else
    echo "Warning: gersemi not found; skipping CMake formatting." >&2
fi

# 3. MATLAB (MISS_HIT mh_style)
if mh=$(find_tool mh_style); then
    if [[ "$mode" == "check" ]]; then
        "$mh" --input-encoding utf-8 "${matlab_targets[@]}" || status=1
    else
        "$mh" --input-encoding utf-8 --fix "${matlab_targets[@]}" || status=1
    fi
else
    echo "Warning: mh_style (miss_hit) not found; skipping MATLAB formatting." >&2
fi

exit "$status"
