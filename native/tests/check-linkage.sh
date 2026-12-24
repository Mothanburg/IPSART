#!/usr/bin/env bash
# Check actual version requirements, including CXXABI, against MATLAB's runtime.
set -euo pipefail
folder=$1
runtime=$2/sys/os/glnxa64/libstdc++.so.6
if [[ ! -f "$runtime" ]]; then
    runtime=$(ldd "$folder/ipsart_cpu.mexa64" | awk '/libstdc\+\+\.so/ {print $3}')
fi
test -f "$runtime"
echo "Checking against $runtime"
versions() {
    readelf --version-info "$1" | grep -oE '(GLIBCXX|CXXABI)_[0-9.]+' | LC_ALL=C sort -u
}
for module in "$folder"/*.mexa64; do
    missing=$(LC_ALL=C comm -23 <(versions "$module") <(versions "$runtime"))
    if [[ -n "$missing" ]]; then
        echo "$module has unsatisfied versions $missing" >&2
        exit 1
    fi
done
deps=$(ldd "$folder/ipsart_cpu.mexa64")
echo "$deps"
if grep -qi vulkan <<< "$deps"; then
    echo "CPU MEX unexpectedly depends on Vulkan" >&2
    exit 1
fi
