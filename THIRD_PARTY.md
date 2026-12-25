# Third-Party Notices

The portable MATLAB sources in IPSART are licensed under the [MIT License](LICENSE). MATLAB and its MEX build tools are proprietary MathWorks products supplied by the user.

- **Eigen**: The optional CPU MEX binary uses [Eigen](https://eigen.tuxfamily.org/) under the [Mozilla Public License 2.0](https://www.mozilla.org/MPL/2.0/). Unmodified upstream releases are available from the [Eigen GitLab repository](https://gitlab.com/libeigen/eigen/-/tags); no Eigen sources are vendored in this repository.
- **OpenMP**: Optional CPU multithreading links against the compiler runtime (e.g., GCC `libgomp` under GPLv3 with the [GCC Runtime Library Exception](https://gcc.gnu.org/onlinedocs/libstdc++/manual/license.html), or the Microsoft MSVC runtime).
- **Vulkan (experimental)**: Experimental GPU builds use [Vulkan-Hpp](https://github.com/KhronosGroup/Vulkan-Hpp/blob/main/LICENSE.txt), [Vulkan-Headers](https://github.com/KhronosGroup/Vulkan-Headers), and [glslang](https://github.com/KhronosGroup/glslang/blob/main/LICENSE.txt) under their respective licenses. Vulkan SDK tools, drivers, and binaries are not distributed in release archives.
- **Public validation fixtures**: The optional scripts in `experiments/` use NumPy and h5py to process third-party radar fixtures referenced in [docs/validation.md](docs/validation.md#public-scenes). Obtain those files directly from their original repositories under their respective data terms; neither scene data nor Python dependencies are packaged in the toolbox.
