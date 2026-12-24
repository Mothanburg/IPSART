# Third-party notices

The portable MATLAB sources are covered by the project [MIT license](LICENSE). MATLAB and the MEX development tools are proprietary MathWorks products supplied by the user.

- The CPU binary uses [Eigen](https://eigen.tuxfamily.org/), distributed under the [Mozilla Public License 2.0](https://www.mozilla.org/MPL/2.0/). Unmodified source releases are available from the [Eigen repository](https://gitlab.com/libeigen/eigen/-/tags). No Eigen sources are vendored.
- Optional OpenMP support uses a compiler runtime such as GCC libgomp under GPLv3 with the [GCC Runtime Library Exception](https://gcc.gnu.org/onlinedocs/libstdc++/manual/license.html), or the MSVC runtime distributed by Microsoft.
- Experimental builds use [Vulkan-Hpp](https://github.com/KhronosGroup/Vulkan-Hpp/blob/main/LICENSE.txt), [Vulkan headers](https://github.com/KhronosGroup/Vulkan-Headers) and [glslang](https://github.com/KhronosGroup/glslang/blob/main/LICENSE.txt) under their respective upstream licenses. SDK tools, drivers and Vulkan binaries are excluded from distributed archives.
- The optional public experiments use NumPy and h5py and reference third-party [radar data](docs/scenes.md). Obtain the files directly from their providers under the applicable data terms. Scene data and Python dependencies are excluded from the toolbox.
