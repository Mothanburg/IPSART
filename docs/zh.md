# IPSART 中文入门

使用 MATLAB R2024b 或更新版本。在源码根目录执行 `addpath toolbox`，然后执行 `buildtool test`。无需启动并行池或安装专业工具箱。新版移除了旧初始化脚本与全局函数。

## 极化处理

输入同尺寸、同精度的复数通道。三通道输入按 HH、HV、VV 排列并假设互易。四通道按 HH、HV、VH、VV 排列。

```matlab
C = ipsart.polsar.fromChannels('C3',hh,hv,vv);
L = ipsart.sar.multilook(C,[3 2]);
T = L.transform();
F = ipsart.polsar.refinedLee(T,6);
[H,alpha,A] = ipsart.polsar.cloudePottier(F);
[P_s,P_d,P_v,P_h] = ipsart.polsar.g4u(F);
```

矩阵是值对象。`F.array()` 返回行、列、矩阵行、矩阵列四维数组，`F.component(1,2)` 读取独立分量。功率为线性量，α 为度。详见[极化算法](polsar.md)。

## 干涉与轨道

控制点及偏移量均按行、列排列，索引从 1 开始。在主影像坐标加偏移量的位置采样从影像。干涉图取主影像乘从影像共轭。轨道采用 ECEF 米、米每秒和相对统一历元的秒数。斜距以米表示，参考相位以弧度表示。初始地面点决定侧视方向。详见[配准和定位示例](insar.md)。

## 后端与验证

多视与 Refined Lee 支持 matlab、cpu、vulkan、auto。自动模式初始使用 MATLAB。Vulkan 目前为实验性后端。只有实体设备数值验证通过且端到端速度达到最快 CPU 路径的 1.5 倍，才会自动选择 Vulkan。参见[构建说明](native.md)和[实测数据格式](validation.md)。
