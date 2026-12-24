# Working on IPSART

Read README.md and the scientific conventions under docs before changing numerical behavior.
Use MATLAB R2024b with only toolbox on the search path. Run `buildtool test`.
Native code lives under native and uses CMake, C++20 and Eigen.
Run the CPU and optional Vulkan checks in docs/native.md.
Keep tests outside the packaged namespace and the native core independent of MATLAB headers.
Do not commit generated binaries or user scenes.
