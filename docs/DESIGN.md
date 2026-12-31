# Flounder 设计

## 目标

1. **goldfish → Cuttlefish**：AOSP 17 guest 用 Cuttlefish（vsoc）虚拟设备，不再用 goldfish/ranchu。
2. **干净的设备树**：`device/windy/flounder` 只做身份和必要的覆盖；其余全部继承 AOSP Cuttlefish。
3. **没有闭源 blob**：不用 GMS、不用 Intel houdini、不用 Google libndk_translation。
4. **ARM64 → x86_64 转译**：用 [DigitalisX64](https://github.com/DigitalisX64) 的开源 Berberis 后端。
5. **下载经 GitHub 中转**：源码用 repo（可配 GitHub manifest 镜像）；镜像/预编译放 GitHub Releases，
   `scripts/fetch-artifacts.sh` / `publish-artifacts.sh`。
6. **构建在远端服务器**：本机（Windows 宿主）只负责跑 crosvm；AOSP 源码与编译在 Linux 构建机上。

## 继承链（AOSP 17 / android17-release）

```
flounder_x86_64.mk                                  device/windy/flounder
└─ device/google/cuttlefish/vsoc_x86_64/phone/aosp_cf.mk
   ├─ $(SRC_TARGET_DIR)/product/core_64_bit.mk
   ├─ $(SRC_TARGET_DIR)/product/generic_system.mk
   ├─ $(SRC_TARGET_DIR)/product/handheld_system_ext.mk
   ├─ $(SRC_TARGET_DIR)/product/telephony_system_ext.mk
   ├─ $(SRC_TARGET_DIR)/product/aosp_product.mk
   ├─ device/google/cuttlefish/shared/phone/device_vendor.mk
   ├─ device/google/cuttlefish/vsoc_x86_64/bootloader.mk
   └─ packages/modules/Virtualization/apex/product_packages.mk

BoardConfig.mk → include device/google/cuttlefish/vsoc_x86_64/BoardConfig.mk
   （它再 include shared/BoardConfig.mk、graphics、camera、sensors、swiftshader、…）
```

`PRODUCT_NAME := flounder_x86_64`、`PRODUCT_DEVICE := vsoc_x86_64`（目录沿用，Cuttlefish 的
fstab/sepolicy/board config 都按这个名字索引）。

## 与 WindyDroid（AOSP 12）的关系

WindyDroid 的 `device/easydroid/easydroid_x86_64` 是 goldfish 设备树 + 自接的 cuttlefish 图形栈
（`ro.hardware.egl=angle`、`hwcomposer.ranchu`、`gralloc.minigbm`…）。Flounder 直接继承
Cuttlefish 的产品，**这些兼容层不再需要**：

| WindyDroid 的补丁 | Flounder 里 |
| --- | --- |
| goldfish pipe / `libEGL_emulation` 替换 | 不需要：Cuttlefish 的 virtio-gpu/gfxstream 原生 |
| `hwcomposer.ranchu`、`gralloc.minigbm` 覆盖 | 由 `device/google/cuttlefish/shared/graphics` 提供 |
| libndk / houdini 的 nativebridge 配置与 sepolicy | Digitalis（见 docs/DIGITALIS.md） |
| Lawnchair 私有权限 allowlist、`PACKAGE_RECENTS` 补丁 | 待评估：AOSP 17 的 Launcher3 / QuickStep 也许直接可用 |
| `easydroid-early.sh` / `easydroid-reinput.sh`（boot-speed 等） | 等 guest 能跑起来后再移植（属 EasyDroid 宿主侧工作） |

## 没有闭源 blob 的边界

- **不用**：GMS、Play services、houdini（Intel 闭源）、libndk_translation（Google 闭源）。
- **用**：AOSP Cuttlefish 的设备代码（Apache-2.0）、Digitalis（Apache-2.0，Berberis 的 arm64 后端）。
- Cuttlefish 内核：走 `device/google/cuttlefish/vsoc_x86_64/kernel.mk`（AOSP 17 的 kernel 预编译/源码
  选择，随 AOSP 源码树发布）。若 AOSP 17 的 kernel 是预编译二进制，要在 NOTICE 里注明来源与许可。

## 路线图

- **P0 脚手架（本提交）**：设备树、manifest、脚本、文档。尚未在 AOSP 源码树里验证。
- **P1 构建机 sync + build**：`scripts/sync.sh` → `scripts/build.sh`，确认 `flounder_x86_64` 能
  lunch 并产出 `out/target/product/vsoc_x86_64/*.img`。
- **P2 crosvm 启动**：用 EasyDroid 的 crosvm（WHPX）把 Flounder 镜像跑起来到 `BOOT_COMPLETED`
  （需要配好 `--gpu gfxstream`、virtio-console 串口、内核 cmdline）。
- **P3 Digitalis 接入**：从源码接入 Digitalis（`frameworks/libs/binary_translation`，android17），
  叠加 Teto 补丁（`patches/teto/`），用 ARM64 APK（割绳子 / 蔚蓝档案）验证。
- **P4 EasyDroid 宿主适配**：启动参数、boot 进度、adb（`EASYDROID_ADB_PORT`）、键位映射等。

## 未决问题

- AOSP 17 的 Cuttlefish 产品里有没有 GMS/Google 专有组件？（`aosp_cf_*` 是 AOSP 产品，应当没有；
  P1 构建后检查 `PRODUCT_PACKAGES`。）
- Digitalis 源码构建的 product 片段（`enable_arm64_to_x86_64.mk`）已在设备树末尾继承；
  待 P1 编译验证。备选的 prebuilt bundle 路径见 docs/DIGITALIS.md。
- 内核：Cuttlefish 的预编译 kernel 是否满足 `ia32_emulation=true` 与 WHPX/crosvm 启动。
- 宿主的 crosvm 目前是 AOSP 12 时代适配的（gfxstream host 等），跑 AOSP 17 guest 可能还要更新。
