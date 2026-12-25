# IPSART

[![CI](https://github.com/Mothanburg/IPSART/actions/workflows/ci.yml/badge.svg)](https://github.com/Mothanburg/IPSART/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/Mothanburg/IPSART)](https://github.com/Mothanburg/IPSART/releases)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![MATLAB](https://img.shields.io/badge/MATLAB-R2024b%2B-orange.svg)](https://www.mathworks.com/)

[English](README.md) · [下载发行版 (Releases)](https://github.com/Mothanburg/IPSART/releases) · [更新日志](CHANGELOG.md) · [贡献指南](CONTRIBUTING.md)

**IPSART** 是一款科研优先的 **MATLAB** 合成孔径雷达（SAR）底层算法工具箱（可选预编译 **C++20** 多线程加速）。

它的定位**不是替代 ESA SNAP 做黑盒端到端生产**，而是面向研究**极化分析、去平地与轨道几何、去大气、SAR 成像**的科研人员：把每一步拆成公式透明、输入输出清晰的 MATLAB 函数，方便直接检视、魔改中间量（协方差/相干矩阵、Refined Lee 方向与权重、配准偏移、基线、参考相位拟合等）并做方法对比实验。

- **零额外 MATLAB 工具箱依赖**：只需基础版 MATLAB R2024b+（不依赖 Image、Signal、Statistics 或 Parallel Computing Toolbox）。
- **无需 C++ 编译器**：Windows 和 Linux 用户可直接下载现成的 C++ 多线程加速包，解压加路径即用。

---

## 1. 下载与安装（1 分钟搞定）

打开 [**GitHub Releases**](https://github.com/Mothanburg/IPSART/releases) 页面，你会看到 4 个文件，按需下载即可（**不需要 `git clone`，不需要装编译器**）：

| 文件名 | 需要下载吗？ | 怎么用 |
|---|---|---|
| **`IPSART-0.1.1.mltbx`** | **必下（所有用户）** | 下载后在电脑上**直接双击**（或拖进 MATLAB 窗口）即可自动安装工具箱。 |
| **`IPSART-0.1.1-win64.zip`** | 可选（Windows 开启 C++ 加速） | 解压到任意目录，把里面的 `bin` 文件夹加入 MATLAB 路径即可（见第 2 节）。 |
| **`IPSART-0.1.1-glnxa64.zip`** | 可选（Linux 开启 C++ 加速） | 解压到任意目录，把里面的 `bin` 文件夹加入 MATLAB 路径即可（见第 2 节）。 |
| `SHA256SUMS` | 可选 | 文件哈希校验和，日常使用可直接忽略。 |

> **macOS 用户**：直接安装 `IPSART-0.1.1.mltbx` 即可正常使用全部纯 MATLAB 功能（目前预编译 C++ 加速包提供 Windows x64 与 Linux x64 版本；macOS 若需要加速可按 [docs/native.md](docs/native.md#building-from-source-advanced) 自行编译）。

安装完 `.mltbx` 后，在 MATLAB 命令行输入一行验证是否成功：

```matlab
ipsart.version()   % 正常应输出 '0.1.1'
```

*（如果你习惯直接用源码：克隆仓库后执行 `addpath('toolbox')` 即可，无需安装 `.mltbx`。）*

---

## 2. 如何开启 C++ 加速（可选，无需写代码、无需编译）

处理大尺寸 SAR 图像时，安装 C++ 加速包可让 5 个最耗时的函数——`multilook`、`refinedLee`、`cloudePottier`、`yamaguchi`、`g4u`——自动启用多线程计算，**数值结果与纯 MATLAB 一致，且完全不需要修改你的算法代码**。

1. 在 [Releases](https://github.com/Mothanburg/IPSART/releases) 页面下载对应系统的压缩包（Windows 下 `win64.zip`，Linux 下 `glnxa64.zip`），解压到一个固定位置（例如 `D:\tools\IPSART-cpu` 或 `~/tools/IPSART-cpu`）。
2. 把解压目录里的 **`bin`** 文件夹加入 MATLAB 路径（任选一种方式）：
   - **方式一（MATLAB 图形界面，推荐）**：点击顶部 **主页 → 设置路径 → 添加文件夹…**，选中解压目录里的 `bin` 文件夹，点击 **保存**（无系统管理员权限时 MATLAB 会自动提示保存到用户目录）。
   - **方式二（命令行，把路径换成你实际解压的位置）**：
     ```matlab
     addpath('D:\tools\IPSART-cpu\bin');             % Linux 示例：addpath('~/tools/IPSART-cpu/bin')
     savepath(fullfile(userpath, 'pathdef.m'));      % 可选：免管理员权限保存路径（或写进 startup.m）
     ```
3. 运行 3 行代码确认 C++ 加速已生效：
   ```matlab
   info = ipsart.capabilities();
   info.cpu.installed    % 显示 logical 1 (true) 即表示 C++ 加速已开启！
   ```

**开启后怎么调用？** 直接照常调用即可！只要 `info.cpu.installed` 为 `true`，5 个支持加速的函数默认（`'auto'`）会自动走 C++ 多线程。你也可以随时查看实际运行的后端，或手动对比 MATLAB 与 C++ 的耗时：

```matlab
% 查看某次调用实际走了哪个后端（装了加速包会显示 'cpu'，否则为 'matlab'）
[F, stats] = ipsart.polsar.refinedLee(T, 6);
disp(stats.backend);

% 如需手动指定后端做速度/精度对比
F_matlab = ipsart.polsar.refinedLee(T, 6, 'matlab');
F_cpp    = ipsart.polsar.refinedLee(T, 6, 'cpu');
```

更多细节（大图分块降内存、源码编译等）见 [docs/native.md](docs/native.md)。

---

## 3. 科研常用上手示例（即拷即跑）

### 示例 A：全极化分析（SLC 通道 → 多视 → Refined Lee → 极化分解 → Pauli 出图）

```matlab
% 实际使用时，把 hh, hv, vv 换成你配准好的复数单视复数据（SLC）
rng(42);
hh = complex(randn(180, 240, 'single'), randn(180, 240, 'single'));
hv = complex(randn(180, 240, 'single'), randn(180, 240, 'single'));
vv = complex(randn(180, 240, 'single'), randn(180, 240, 'single'));

% 1. 构建 3x3 协方差矩阵 C3 -> 3x2 多视 -> 转换到 Pauli 相干矩阵 T3
C = ipsart.polsar.fromChannels('C3', hh, hv, vv);
L = ipsart.sar.multilook(C, [3 2]);
T = L.transform();

% 2. Refined Lee 斑点滤波（等效视数 ENL = 3*2 = 6；装了 C++ 包会自动加速）
F = ipsart.polsar.refinedLee(T, 6);

% 3. Cloude-Pottier (H/alpha/A) 与 G4U 四分量分解
[H, alpha, A] = ipsart.polsar.cloudePottier(F);
[Ps, Pd, Pv, Ph] = ipsart.polsar.g4u(F);

% 4. Pauli RGB 假彩色显示（实测 SAR 影像推荐使用 'percentile' 2%-98% 拉伸）
imagesc(ipsart.visualization.pauliRGB(F, 'percentile'));
axis image off;
```

> 手头是 **ENVI `.bin/.hdr` 文件** 或 **PolSARpro 导出的 `T3` 文件夹**？可直接复制 [docs/polsar.md](docs/polsar.md#1-loading-your-data) 中的数据导入脚本。

### 示例 B：Sentinel-1 双极化分析（`VV` / `VH`）

```matlab
% 传入复数 VV、VH 通道，并显式标明通道顺序
C2 = ipsart.polsar.fromChannels('C2', vv, vh, {'VV', 'VH'});
C2 = ipsart.sar.multilook(C2, [4 1]);
F2 = ipsart.polsar.refinedLee(C2, 4);

% 双极化 H/alpha 分解，以及 Mascolo 等人 (2022) 双极化模型分解
[H, alpha, A] = ipsart.polsar.cloudePottier(F2);
[ms, mv, alphaModel, delta] = ipsart.experimental.dualPolModelBased(F2, 'V');
```

### 示例 C：基础干涉处理（配准 → 重采样 → 干涉图 → 去参考相位 → 相干性与滤波）

```matlab
% 实际使用时，将 ref 和 sec 换为主、从景复数 SLC 影像
pts = ipsart.insar.controlPoints(ref, 24, 24);
[coarse, quality] = ipsart.insar.coarseOffsets(ref, sec, pts, 16, 6);
shifts = ipsart.insar.dftOffsets(ref, sec, pts, coarse, 16);
keep = ipsart.insar.inliers(shifts, quality);
model = ipsart.insar.fitOffsets(pts(keep, :), shifts(keep, :), 1);

secAligned = ipsart.insar.resample(sec, model, size(ref), 'sinc');
z = ipsart.insar.interferogram(ref, secAligned);
flat = ipsart.insar.removePhase(z, refPhase);          % refPhase 为标量或同尺寸相位矩阵（弧度）
gamma = ipsart.insar.coherence(ref, secAligned, [7 7], refPhase);
filtered = ipsart.insar.goldstein(flat, 0.5, 32, 3);
```

> 需要根据 ECEF 轨道计算平地/地形参考相位 `refPhase`、空间基线（$B_\perp, B_\parallel$）或多景同名点预叠加（`stackCreating`）？详见 [docs/insar.md](docs/insar.md)。

---

## 4. 能力版图与路线图

| 研究方向 | 状态 | 核心原语 |
|---|---|---|
| **极化分析**（`+polsar`、`+sar`、`+visualization`、`+experimental`） | **`v0.1.0`** | 打包厄米 `C2–C4`/`T2–T4` 值对象、`multilook`、`lookNumber`、`labelPooling`、可拆解 Refined Lee（`leeDirection`/`leeStatistics`/`leeWeight`/`refinedLee`）、全极化与双极化 `cloudePottier`、`freemanDurden`、`yamaguchi`、`g4u`、`dualPolModelBased`、Wishart/$G^0$ `classify`、`PolBPT`、`pauliRGB`、`histStretch`、`hist2d` |
| **去平地 / 轨道几何与基础干涉**（`+insar`、`+geometry`、`+io`） | **`v0.1.0`** | `stackCreating` 预叠加、粗/精/DFT 亚像素配准、线性与 Hann-sinc 重采样、`interferogram`、`removePhase`、`coherence`、`goldstein`、ECEF `Orbit`（Hermite 与 Lagrange）、`radarGrid`、含大地高程的 `groundPoint`、`radarCoordinates`、`baseline`（$B_\perp, B_\parallel$、入射角）、`referencePhase`、采样多项式相位拟合、`readEnvi`/`writeEnvi` |
| **去大气**（`+atmosphere`） | `v0.2.0` | 对流层相位-高程回归分离、湍流 APS 空间滤波、相位闭合与残差诊断 |
| **SAR 成像**（`+imaging`） | `v0.3.0` | 点目标回波仿真、脉冲压缩、RDA/CSA/BP 基础算子与 IRW/PSLR/ISLR 指标 |

---

## 5. 常见疑问（FAQ）

- **一定要装 C++ 加速包吗？**
  不需要。只装 `IPSART-0.1.1.mltbx` 就能用全部功能，结果完全一致；只有处理较大图像觉得纯 MATLAB 慢时，再额外解压 `win64.zip` / `glnxa64.zip` 即可。
- **需要自己折腾 Vulkan 或显卡驱动吗？**
  不需要。Vulkan 目前只是给开发者准备的实验性后端，日常科研只需 `.mltbx`（加可选 CPU `.zip`）。
- **我自己的 ENVI 或 PolSARpro 数据怎么读进来？**
  ENVI 格式直接用 `ipsart.io.readEnvi('文件路径.bin')`（会自动找同目录 `.hdr`）；PolSARpro `T3` 文件夹的完整读取拼接代码见 [docs/polsar.md](docs/polsar.md#1-loading-your-data)。
- **怎么批量运行仓库自带的合成数据示例？**
  源码用户执行 `addpath toolbox examples` 后，直接调用 `polsarExample()`、`insarExample()`、`geometryExample()`、`accelerationExample()`。

---

## 6. 专题文档导航

| 文档（English） | 内容概览 |
|---|---|
| [**极化分析实用指南**](docs/polsar.md) | SLC / ENVI / PolSARpro 数据导入、全极化与双极化流程、参数速查表与完整公式 |
| [**干涉配准与轨道几何指南**](docs/insar.md) | `stackCreating` 预叠加、亚像素配准、Hermite/Lagrange 轨道、去平地/地形相位与基线计算 |
| [**C++ 加速安装与进阶指南**](docs/native.md) | 预编译 CPU 加速包安装与验证、大图分块调优，以及可选的源码编译说明 |
| [**数值验证与实测基准**](docs/validation.md) | *（可选阅读）* 复现 ALOS-1 Rio Branco / Etna 实测精度基准与自定义实测场景测试 |

---

## 引用与许可

学术研究中使用 IPSART 请引用 Yinghao Hu, *IPSART*（建议记录 `ipsart.version()`），可直接导入 [CITATION.cff](CITATION.cff) 或 [docs/IPSART.bib](docs/IPSART.bib)。

本项目采用 [MIT 许可](LICENSE) 开源，第三方依赖说明见 [THIRD_PARTY.md](THIRD_PARTY.md)。*（旧版全局函数接口保留在 `v0.01` 标签，升级差异见 [CHANGELOG.md](CHANGELOG.md)。）*
