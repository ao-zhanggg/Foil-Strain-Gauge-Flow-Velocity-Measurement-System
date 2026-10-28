# Foil Strain Gauge Flow Velocity Measurement System — 箔式应变片水流速测量系统

[English](#english) | [中文](#中文)

**License / 许可：** [CC BY 4.0](LICENSE) — 署名即可自由使用、复制、修改与分发（包括商业用途）。
**Status / 状态：** 仓库当前为私有；随附的论文正式发表后转为公开。

---

<a name="english"></a>
## English

A teaching-oriented instrument that measures water flow velocity with a foil strain gauge bonded to a stainless-steel cantilever beam. One firmware target and three clients share the same BLE link and the same English terminology.

### Repository layout

| Path | Content |
|------|---------|
| `ESP32-blueteeth.cpp` | Firmware for the ESP32 acquisition board (single-file Arduino sketch) |
| `wechat_miniprogram/` | WeChat Mini Program client (source tree, open with WeChat DevTools) |
| `harmonyos_app/` | HarmonyOS client written in ArkTS (DevEco Studio project) |
| `android_app/` | Android client written in Kotlin (Android Studio project) |
| `docs/` | Circuit schematic, PCB layout and views, bill of materials and measured data |

### Firmware <-> client link

| Item | Value |
|------|-------|
| Service UUID | `4fafc201-1fb5-459e-8fcc-c5c9c331914b` |
| Characteristic UUID | `beb5483e-36e1-4688-b7f5-ea07361b26a8` |
| Transport | BLE notify, about 5 Hz (one frame every 200 ms) |
| Payload | Either an ASCII string such as `3.300` (current firmware) or 4-byte little-endian IEEE 754 `float32` |

The firmware averages 50 ADC samples taken 2 ms apart (100 ms, i.e. five 50 Hz mains periods) to reject mains hum, converts them with `(averageRaw / 4095.0) * 3.3`, and then sends the voltage with three decimals.

### Calibration model

```
U = k * v^2 + U0
```

- `U` bridge output (V), `v` flow velocity (m/s), `k` system coefficient, `U0` zero offset (V)
- `k` can be derived from beam geometry and material constants, or fitted by least squares from measured pairs - both paths are supported by the clients

### Measured data

- `docs/calibration_points.csv` - five reference points used to fit `k` and `U0`
- `docs/validation_data_20points.csv` - twenty pump levels with reference velocity, measured velocity and relative error

All three clients ship bilingual interfaces; the English wording follows the APS-style terminology used in the accompanying paper, so the wording is identical across platforms.

### Board design

- `docs/circuit_schematic.pdf` - circuit schematic of the signal-conditioning board
- `docs/pcb_layout.pdf` - PCB fabrication drawing
- `docs/pcb_top_layer.png` - top layer
- `docs/pcb_bottom_layer.png` - bottom layer
- `docs/pcb_3d_preview.png` - 3D preview of the assembled board
- `docs/bill_of_materials.csv` - bill of materials (28 components)

### Releases

Packaged source trees are attached to releases as `wechat_miniprogram.zip`, `harmonyos_app.zip` and `android_app.zip`.

A debug APK built from `android_app/` is attached as `android_app-debug.apk` (sideload only, not a store build).

An **unsigned** HarmonyOS package built from `harmonyos_app/` is attached as `harmonyos_app-debug-unsigned.hap`; sign it with your own HarmonyOS certificate in DevEco Studio before installing.

---

<a name="中文"></a>
## 中文

面向教学实验的流速测量装置：以不锈钢悬臂梁为弹性元件、箔式应变片为敏感元件，通过 BLE 把电桥输出电压送到三个客户端。下位机只有一个固件，上位机有三端，协议与英文术语三端统一。

### 仓库结构

| 路径 | 内容 |
|------|---------|
| `ESP32-blueteeth.cpp` | ESP32 采集板固件（单文件 Arduino sketch） |
| `wechat_miniprogram/` | 微信小程序端源码（微信开发者工具直接打开） |
| `harmonyos_app/` | HarmonyOS 端（ArkTS，DevEco Studio 工程） |
| `android_app/` | Android 端（Kotlin，Android Studio 工程） |
| `docs/` | 原理图、PCB 制版与分层图、BOM、实测数据 |

### 固件与客户端通信

| 项目 | 值 |
|------|-------|
| 服务 UUID | `4fafc201-1fb5-459e-8fcc-c5c9c331914b` |
| 特征值 UUID | `beb5483e-36e1-4688-b7f5-ea07361b26a8` |
| 通信方式 | BLE notify，约 5 Hz（每帧 200 ms） |
| 数据格式 | ASCII 字符串（如 `3.300`，当前固件）或 4 字节小端 IEEE 754 `float32` |

固件连续取 50 次 ADC 采样、每次间隔 2 ms（共 100 ms，正好覆盖 5 个 50 Hz 工频周期）以抑制工频干扰，再按 `(averageRaw / 4095.0) * 3.3` 换算电压，保留 3 位小数后发出。

### 标定模型

```
U = k * v^2 + U0
```

- `U` 电桥输出（V）、`v` 流速（m/s）、`k` 系统系数、`U0` 零点偏移（V）
- `k` 可由梁的几何与材料参数理论计算，也可由实测数据最小二乘拟合得到，三端均支持两种方式

### 实测数据

- `docs/calibration_points.csv` — 用于拟合 `k` 与 `U0` 的 5 个标定点
- `docs/validation_data_20points.csv` — 20 个水泵档位的参考流速、实测流速与相对误差

三端均提供中英双语界面；英文术语采用随附论文的 APS 写法，三端表述完全一致。

### 电路板

- `docs/circuit_schematic.pdf` — 信号调理板原理图
- `docs/pcb_layout.pdf` — PCB 制版图
- `docs/pcb_top_layer.png` — 顶层
- `docs/pcb_bottom_layer.png` — 底层
- `docs/pcb_3d_preview.png` — 装配 3D 预览
- `docs/bill_of_materials.csv` — 物料清单（28 个器件）

### 发布

打包后的源码随 Release 附件分发：`wechat_miniprogram.zip`、`harmonyos_app.zip`、`android_app.zip`。

另外附有 `android_app-debug.apk`（由 `android_app/` 构建的调试包，仅供直接安装测试，非商店正式包）。

另附 `harmonyos_app-debug-unsigned.hap`（由 `harmonyos_app/` 构建的**未签名**包，安装前需在 DevEco Studio 用自己的证书签名）。
