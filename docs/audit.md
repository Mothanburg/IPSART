# Baseline audit · 230a1c4

Static inspection before migration. The old code requires MATLAB and the old bridge.
These are regression targets, not measurements of an installed release.

| Area | Observation | Acceptance case |
|---|---|---|
| PolC2, PolT2, PolT3, PolT4 | Unnormalised sums change power. Direct T3 doubles the third power. | Compare direct and transformed outer products, complex round trips and traces for 2–4 channels. |
| CloudePottier | The entropy loop tests the whole probability vector and takes absolute eigenvalues. | Rank two in three dimensions gives log(2)/log(3). Reject indefinite inputs. |
| FreemanDurden, Yamaguchi | Multiplying inactive singular branches by zero propagates NaNs. The co-pol ratio includes complex T12 instead of T22. | Pure targets, zero power, sign of imbalance and energy balance. |
| RefinedLeeFilting | Signed gradients and min(0,max(b,1)) give asymmetric selection and constant zero gain. | Both contrast directions, nonzero gain, replicated corners and tile seams. |
| CrossCorrRegistrating | Reference times conjugate secondary yields the opposite lag to a secondary sampling displacement. | Shift in two axes and resample back, including fractional shifts. |
| OrbitVector, Times2GroundXYZ | Component seconds, integer time constraints, swapped axes, missing square and row/column broadcasting. | Irregular epochs over one minute, known ellipsoid target and independent phase sign. |
| Native | Global host and monolithic SDK linkage, separate implementations with differing conventions. | Standalone C++ tests, CPU-only MEX loading, and differential tests on both precisions. |

Reproduce the old sources with `git show 230a1c4:PolSAR/PolT3.m` etc.
Version 0.1.0 intentionally breaks the old API. Add only the toolbox directory to the MATLAB path.
