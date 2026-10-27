# Foil Strain Gauge Flow Velocity Measurement System

A teaching-oriented instrument that measures water flow velocity with a foil strain gauge bonded to a stainless-steel cantilever beam. One firmware target and three clients share the same BLE link and the same English terminology.

## Repository layout

| Path | Content |
|------|---------|
| `ESP32-blueteeth.cpp` | Firmware for the ESP32 acquisition board (single-file Arduino sketch) |
| `wechat_miniprogram/` | WeChat Mini Program client (source tree, open with WeChat DevTools) |
| `harmonyos_app/` | HarmonyOS client written in ArkTS (DevEco Studio project) |
| `android_app/` | Android client written in Kotlin (Android Studio project) |
| `docs/` | Circuit schematic, PCB layout, top / bottom layer views, 3D board preview, bill of materials and measured data records |

## Firmware <-> client link

| Item | Value |
|------|-------|
| Service UUID | `4fafc201-1fb5-459e-8fcc-c5c9c331914b` |
| Characteristic UUID | `beb5483e-36e1-4688-b7f5-ea07361b26a8` |
| Transport | BLE notify, about 5 Hz (one frame every 200 ms) |
| Payload | Either an ASCII string such as `3.300` (current firmware) or 4-byte little-endian IEEE 754 `float32` |

The firmware averages 50 ADC samples taken 2 ms apart (100 ms, i.e. five 50 Hz mains periods) to reject mains hum, converts them with `(averageRaw / 4095.0) * 3.3`, and then sends the voltage with three decimals.

## Calibration model

```
U = k * v^2 + U0
```

- `U` bridge output (V), `v` flow velocity (m/s), `k` system coefficient, `U0` zero offset (V)
- `k` can be derived from beam geometry and material constants, or fitted by least squares from measured pairs - both paths are supported by the clients

## Measured data

- `docs/calibration_points.csv` - five reference points used to fit `k` and `U0`
- `docs/validation_data_20points.csv` - twenty pump levels with reference velocity, measured velocity and relative error

All three clients ship bilingual interfaces; the English wording follows the APS-style terminology used in the accompanying paper, so the wording is identical across platforms.

## Board design

- `docs/pcb_layout.pdf` - PCB fabrication drawing of the signal-conditioning board
- `docs/pcb_top_layer.png` - top layer
- `docs/pcb_bottom_layer.png` - bottom layer
- `docs/pcb_3d_preview.png` - 3D preview of the assembled board

## Releases

Packaged source trees are attached to releases as `wechat_miniprogram.zip`, `harmonyos_app.zip` and `android_app.zip`.
