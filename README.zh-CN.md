# IPSART

[English](README.md) · MATLAB 干涉与极化合成孔径雷达工具箱

当前为 0.1.0 开发版。源码面向 MATLAB R2024b 及更新版本。基础算法无需额外工具箱。历史版本保留在 `v0.01` 标签。请使用 `ipsart` 命名空间，移除旧的全局函数路径。

## 从源码开始

在仓库根目录运行以下命令。四个示例分别生成输入，可独立运行。

```matlab
addpath toolbox examples
disp(ipsart.version())
disp(ipsart.capabilities())
pol = polsarExample();
pair = insarExample();
fit = geometryExample();
timing = accelerationExample();
buildtool test
```

用 `ipsart.io.readEnvi` 读取已定标的复数通道。极化矩阵为值对象，`component(i,j)`、`array()` 和 `span()` 可查看中间量。C2 的默认通道为 HH、VV，其他组合需注明通道顺序。例如 `ipsart.polsar.fromChannels('C2',vv,vh,{'VV','VH'})` 禁止转换到 T2。

干涉配准偏移按行、列排列，由主影像指向从影像。复数相干窗口可用 `dftOffsets` 做局部亚像素细化，配合 `resample` 的 `'sinc'` 选项。轨道位置和斜距以米计，时间为相对历元的秒数。五阶相位拟合需使用独立采样点验证弧度误差。

## 验证与发行

运行 `buildtool cpu` 编译并加载 CPU MEX。Vulkan 仅供实验，需单独构建。自动选择要求实体设备通过数值验证，且端到端速度至少达到最快 CPU 路径的 1.5 倍。File Exchange 工具箱只包含便携版本，发行时按平台另附通过测试的 CPU 扩展。

参阅[极化](docs/polsar.md)、[干涉与定位](docs/insar.md)、[构建与安装](docs/native.md)、[公开实测数据](docs/scenes.md)和[贡献指南](CONTRIBUTING.md)。引用时请记录 `ipsart.version()`、Git 提交、处理参数及实际后端，参考[文献库](docs/IPSART.bib)。项目采用 [MIT 许可](LICENSE)。
