<p align="center">
  <img src="assets/flounder-logo.png" alt="Flounder logo" width="240">
</p>

# Flounder

**Flounder（比目鱼）** 是 WindyDroid 的下一代设备树：把 **goldfish / ranchu** 虚拟设备整个搬到
**Cuttlefish（vsoc）** 上，做成一套干净的、**不含任何闭源 blob** 的 AOSP 设备树。

- 基线：AOSP 17（`android17-release`）的 Cuttlefish x86_64 phone 产品
- 设备：Cuttlefish vsoc x86_64（crosvm / WHPX 宿主，EasyDroid 的下一版 guest）
- ARM64 → x86_64 转译：**[DigitalisX64](https://github.com/DigitalisX64)**（基于 AOSP Berberis 的开源实现，
  从源码构建，叠加 `patches/teto/` 中的 Teto 补丁）
- 许可证：Apache-2.0（见 [LICENSE](LICENSE)）

> **状态：脚手架阶段。** 设备树与脚本已经写好，但**还没有在真正的 AOSP 17 源码树里跑过构建**。
> 下一步是在远端构建机上 `repo sync` + `lunch flounder_x86_64`，见 [docs/BUILD.md](docs/BUILD.md)。

## 为什么是 Cuttlefish

WindyDroid（AOSP 12）是 goldfish/ranchu 设备树：virtio-gpu 的 goldfish pipe、`libEGL_emulation`、
`hwcomposer.ranchu`……在 crosvm 下只能靠大量兼容层（AOSP 的 cuttlefish 图形栈）才跑得起来。

Cuttlefish 本身就是 **为虚拟化宿主（crosvm / qemu）设计的 AOSP 参考虚拟设备**：

- 图形走 `virtio-gpu` + gfxstream / ANGLE，不需要 goldfish pipe
- 网络、蓝牙、相机、传感器、定位都是标准 virtio 设备
- 全部在 AOSP 源码树里，Apache-2.0，没有 GMS / 厂商 blob

所以 Flounder 不再修修补补 goldfish，而是**继承 Cuttlefish 产品**，只做 WindyDroid / EasyDroid 需要的最小改动。

## 仓库结构

```
Flounder/
├── assets/flounder-logo.png        # 项目图标（用户提供）
├── device/windy/flounder/          # 设备树（拷进 AOSP 源码树的 device/windy/flounder）
│   ├── AndroidProducts.mk          # 注册 flounder_x86_64 产品 / lunch 组合
│   ├── BoardConfig.mk              # 继承 device/google/cuttlefish/vsoc_x86_64/BoardConfig.mk
│   ├── flounder_x86_64.mk          # 产品：继承 Cuttlefish x86_64 phone，覆盖品牌名
│   └── README.md
├── local_manifests/flounder.xml    # repo local manifest：Flounder + Digitalis 源码项目
├── patches/teto/                   # Teto 补丁（叠加在 Digitalis 源码上）
├── scripts/sync.sh                 # repo init + sync（AOSP 17 + local manifest）
├── scripts/build.sh                # lunch flounder_x86_64 + m
├── scripts/fetch-artifacts.sh      # 经 GitHub Releases 取产物/预编译（中转）
├── scripts/publish-artifacts.sh    # 把镜像/预编译发到 GitHub Releases（中转）
├── docs/DESIGN.md                  # 设计：继承链、与 WindyDroid 的差异、路线图
├── docs/BUILD.md                   # 远端构建机上的构建步骤
└── docs/DIGITALIS.md               # DigitalisX64 转译层的接入方式与现状
```

## 快速开始

在**远端 Linux 构建机**（不是 Windows 宿主）上：

```bash
git clone https://github.com/Windy-Studio-Dev/Flounder.git
cd Flounder
./scripts/sync.sh                 # repo init AOSP android17-release + local manifest + repo sync
./scripts/build.sh                # source envsetup.sh; lunch flounder_x86_64-trunk_staging-userdebug; m
```

产物在 `out/target/product/vsoc_x86_64/`（`system.img` / `vendor.img` / `product.img` / …）。
`./scripts/publish-artifacts.sh v0.1.0` 把镜像打包发到本仓库的 GitHub Release（**下载经 GitHub 中转**）。

## 设计要点

| 项 | WindyDroid（AOSP 12，goldfish） | Flounder（AOSP 17，Cuttlefish） |
| --- | --- | --- |
| 设备树 | `device/easydroid/easydroid_x86_64` | `device/windy/flounder`，继承 `device/google/cuttlefish` |
| 产品 | `easydroid_x86_64` | `flounder_x86_64`（继承 `aosp_cf_x86_64_phone`） |
| 图形 | goldfish pipe → 自接 cuttlefish 图形栈 | Cuttlefish 原生 `virtio-gpu` / gfxstream / ANGLE |
| ARM 转译 | libndk / libhoudini（闭源） | **DigitalisX64**（开源 Berberis 后端） |
| 闭源 blob | 含 Intel/Google 转译库 | **零**（不用 GMS、houdini、libndk） |
| 内核 | `kernel/common` 5.10 自编 | Cuttlefish 的 `kernel/prebuilt`/`kernel/common`（按 AOSP 17 的 vsoc_x86_64/kernel.mk） |

更多见 [docs/DESIGN.md](docs/DESIGN.md)。

## 协议 / 许可

Apache License 2.0。设备树与脚本由 WindyStudio 编写；Cuttlefish 的 makefile 与 Digitalis 的转译层
来自各自上游（Apache-2.0），见 [NOTICE](NOTICE)。
