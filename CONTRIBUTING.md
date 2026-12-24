# Contributing

Use MATLAB R2024b or newer from the repository root. Keep only the new `toolbox` on the source path. Run `buildtool test` for module reports in `build/*-junit.xml`. For an independent language check use `octave --quiet --eval "addpath toolbox tests; regression"`. Run the [native checks](docs/native.md) for backend changes.

Include a small deterministic failure case, units, an independent expected value, a tolerance and the reason for it. Document conventions and add research citations to [IPSART.bib](docs/IPSART.bib). Include both precisions for acceleration changes. Keep user imagery, build outputs, generated binaries and credentials out of Git.

## Releases

1. Change the semantic version in `toolbox/+ipsart/version.m`. Run `python3 scripts/release.py --sync`, update the changelog and check the changes. CMake and MATLAB package metadata use the numeric core. Artifact names and runtime queries retain prerelease suffixes.
2. Review MATLAB and native CI, [scene results](docs/scenes.md) and separate physical GPU reports for Linux and Windows. Vulkan stays experimental while physical validation is pending. Check the package on clean installations with `buildtool installTest`.
3. A matching non-development `v` tag triggers GitHub Release after all required jobs pass. The workflow uses R2024b artifacts, marks prereleases, checks the expected platform set and publishes SHA256SUMS. Only submit the portable .mltbx to File Exchange.
4. After a formal release is archived by Zenodo, record the issued version DOI in CITATION.cff, the software BibTeX entry and README. Keep the DOI linked to the version it identifies.
