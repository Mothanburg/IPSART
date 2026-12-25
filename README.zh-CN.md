# IPSART

[![CI](https://github.com/Mothanburg/IPSART/actions/workflows/ci.yml/badge.svg)](https://github.com/Mothanburg/IPSART/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![MATLAB](https://img.shields.io/badge/MATLAB-R2024b%2B-orange.svg)](https://www.mathworks.com/)

[English](README.md) · [更新日志](CHANGELOG.md) · [贡献指南](CONTRIBUTING.md)

**IPSART** 是一个科研优先的 **MATLAB + C++20 MEX** 合成孔径雷达（SAR）底层算法工具套件。

它的定位**不是替代 ESA SNAP 做黑盒端到端生产**，而是服务于研究**极化分析、去平地与轨道几何、去大气、SAR 成像**的科研人员：每个处理步骤都公式透明、返回可检视可替换的中间量，便于开展方法对比与数值复现实验。

> 当前为 `0.1.0-dev` 开发版（历史旧版保留在 `v0.01` 标签）。运行 `ipsart.version()` 查看版本号，`ipsart.capabilities()` 查看原生加速模块与精度支持。

## 能力版图与路线图

| 研究方向 | 目标版本 | 核心原语 |
|---|---|---|
| **极化分析**（`+polsar`、`+sar`、`+experimental`） | **`v0.1.0`** | 打包厄米 `C2–C4`/`T2–T4` 值对象、实平面基变换、多视与 `lookNumber`/`labelPooling`、可拆解 Refined Lee（支持浮点 ENL）、全极化与双极化 Cloude–Pottier、Freeman–Durden、Yamaguchi、G4U、Wishart/$G^0$、PolBPT、双极化模型分解 |
| **去平地 / 轨道几何与基础干涉**（`+geometry`、`+insar`） | **`v0.1.0`** | ECEF `Orbit`（Hermite 与高阶 Lagrange）、含大地高程的零多普勒 `groundPoint`、`radarCoordinates`、`baseline`（$B_\perp, B_\parallel$、LOS、入射角）、可变阶参考相位拟合、`stackCreating` 预叠加、粗/精/DFT 配准、模型或位移场重采样、相干性与 Goldstein 滤波 |
| **去大气**（`+atmosphere`） | `v0.2.0` | 对流层相位-高程回归分离、湍流 APS 空间滤波、相位闭合与残差诊断 |
| **SAR 成像**（`+imaging`） | `v0.3.0` | 点目标回波仿真、脉冲压缩、RDA/CSA/BP 基础算子与 IRW/PSLR/ISLR 指标 |

## 快速上手

便携版本仅依赖 **基础 MATLAB R2024b+**（无需 Statistics、Image、Signal 或并行计算工具箱），并兼容 GNU Octave 交叉回归验证。

```matlab
addpath toolbox examples

disp(ipsart.version());
disp(ipsart.capabilities());

% 运行四个自包含合成数据示例
pol    = polsarExample();
pair   = insarExample();
fit    = geometryExample();
timing = accelerationExample();

% 运行完整回归测试
buildtool test
```

### 核心约定速查

- **极化矩阵**：输入同尺寸、同精度的复数通道（三通道按 `HH, HV, VV` 互易排列；四通道按 `HH, HV, VH, VV`）。值对象支持 `component(i,j)`、`array()`、`span()`、`crop()`、`castPrecision()`。Sentinel-1 等共/交叉双极化可显式指定 `{'VV','VH'}`，支持双极化 `cloudePottier` 与 `dualPolModelBased`，但禁止转换到 Pauli `T2`。
- **干涉配准与预叠加**：坐标与偏移均按 1-based `[row col]` 排列，偏移量由主影像指向从影像。`stackCreating` 按整数同名点裁剪公共交集；`dftOffsets` 做局部复数亚像素配准；`resample` 支持多项式模型或直接二维位移场。
- **轨道与去平地**：采用 ECEF 坐标（米、米/秒）与统一历元秒数。稀疏 60 s 状态矢量建议使用 `Orbit(t, p, v, 'lagrange')`；`groundPoint` 与 `referencePhase` 默认在零高程椭球面求解，也可传入大地高程 `height`。
- **原生加速**：安装 `ipsart_cpu` MEX 后，所有支持加速的函数在默认 `'auto'` 模式下会自动启用 CPU 加速；Vulkan 保持为实验性可选后端。

## 文档导航

- [极化分析与算法公式（English）](docs/polsar.md)
- [干涉配准、轨道几何与基线（English）](docs/insar.md)
- [原生 CPU/Vulkan 构建与安装（English）](docs/native.md)
- [数值验证与公开实测数据（English）](docs/validation.md)

## 引用与许可

学术使用请引用 Yinghao Hu, *IPSART*，并记录 `ipsart.version()`、Git 提交、关键参数与实际后端，参考 [CITATION.cff](CITATION.cff) 与 [docs/IPSART.bib](docs/IPSART.bib)。项目基于 [MIT 许可](LICENSE) 开源，第三方依赖说明见 [THIRD_PARTY.md](THIRD_PARTY.md)。
