# DigitalisX64 转译层

Flounder 用 [DigitalisX64](https://github.com/DigitalisX64) 提供的 **开源 ARM64 → x86_64 转译层**
替换原来的闭源方案（Intel houdini、Google libndk_translation）。它基于 AOSP 的
**Berberis** 框架，给 arm64-v8a 应用在 x86_64 guest 上提供运行能力。

## 现状（已确认的事实）

- Digitalis 的 `digitalis` 仓库分支：`android16`、`android17`、`android-latest-release`。
  对应 AOSP 分支 `android16-qpr2-release` / `android17-release`。
- `digitalis_prebuilts` 仓库发布 **binary-only bundle**（GitHub Releases，每个约 7.8 MB）：
  - `android17-2026-11-23-5d66dd11`、`android16-2026-11-23-246557a3`
  - 每个 release 包含：bundle tar.gz、`SHA256SUMS`、`MANIFEST.txt`、`SOURCES.json`
- bundle 内容（解压后）：
  - `digitalis-prebuilts.mk` —— AOSP 产品集成片段（`PRODUCT_COPY_FILES` + native-bridge 属性）
  - `system/lib64/libberberis_arm64.so`（native bridge 转译器，x86-64 宿主侧）、
    `libberberis_exec_region.so`、`libberberis_proxy_*.so`（NDK 代理）
  - `system/bin/berberis_program_runner_arm64`、`berberis_program_runner_binfmt_misc_arm64`
  - `system/lib64/arm64/*.so`（arm64 客座库，含 `libc.so`、`libandroid_runtime.so`、
    `libnative_bridge_vdso.so`、`ld-android.so` 等）
  - `system/bin/arm64/{app_process64,linker64}`
  - `system/etc/ld.config.arm64.txt`、`system/etc/init/berberis.rc`、
    `system/etc/binfmt_misc/arm64_{dyn,exe}`
- 属性：`ro.dalvik.vm.native.bridge=libberberis_arm64.so`、
  `ro.dalvik.vm.isa.arm64=x86_64`、`ro.enable.native.bridge.exec=1`
- 许可：Apache-2.0（bundle 里带 `LICENSE`、`SOURCES.json` 记录上游 commit）

## Flounder 的接入方式

1. 把 bundle 放进 AOSP 源码树（`scripts/fetch-digitalis.sh` 自动完成，经 GitHub 下载）：

   ```bash
   ./scripts/fetch-digitalis.sh              # -> vendor/digitalis/prebuilts/
   ```

2. 设备树已经在产品里继承它（`device/windy/flounder/flounder_x86_64.mk`）：

   ```makefile
   $(call inherit-product, vendor/digitalis/prebuilts/digitalis-prebuilts.mk)
   ```

   继承放在产品末尾，确保 `ro.dalvik.vm.native.bridge` 的覆盖生效（bundle README 要求
   在 `runtime_libart.mk` 之后）。

3. Board ABI：Cuttlefish 的 `vsoc_x86_64/BoardConfig.mk` 已经声明
   `TARGET_NATIVE_BRIDGE_ARCH := arm64` / `TARGET_NATIVE_BRIDGE_ABI := arm64-v8a`
   （以及 32 位 arm 的 2nd arch），Flounder 的 `BoardConfig.mk` 直接 include 它，无需重复声明。

4. 校验（bundle 自带）：

   ```bash
   cd vendor/digitalis/prebuilts && sha256sum -c SHA256SUMS
   readelf -h system/lib64/libberberis_arm64.so | grep Machine   # X86-64
   readelf -h system/lib64/arm64/libc.so | grep Machine           # AArch64
   ```

## 与 WindyDroid 的 nativebridge 对比

| 项 | WindyDroid（AOSP 12） | Flounder（AOSP 17） |
| --- | --- | --- |
| 转译库 | `libhoudini.so`（Intel，闭源）或 `libndk_translation.so`（Google，闭源） | `libberberis_arm64.so`（Digitalis，Apache-2.0） |
| 代理库 | `libndk_translation_proxy_*` | `libberberis_proxy_*` |
| 执行区 | `exec_region` | `libberberis_exec_region.so` |
| 属性 | `ro.dalvik.vm.native.bridge=libndk_translation.so` / `libhoudini.so` | `ro.dalvik.vm.native.bridge=libberberis_arm64.so` |
| 配置位置 | `/system/lib64/arm64`、`/system/lib/arm`、`/etc/init/armbridge/` | bundle 自带 `system/etc/ld.config.arm64.txt`、`system/etc/init/berberis.rc` |

## 注意事项

- **AOSP 版本必须匹配**：bundle 与 AOSP 发布版本绑定（`MANIFEST.txt` 里的
  `aosp-release: android17`）。混用不同 AOSP 版本的 bundle 不受支持。
- bundle 是 **binary-only**：只提供可执行文件与配置，没有源码。要改转译行为需要
  用 Digitalis 的源码仓库（`platform_frameworks_libs_binary_translation`）自己构建。
- Cuttlefish 的 sepolicy 是 AOSP 的；bundle 的 `berberis.rc` 与 binfmt_misc 规则需要确认
  在 Cuttlefish 的 init 下能正确挂载（P2 阶段实测）。
- 宿主的 crosvm 是 AOSP 12 时代适配的；AOSP 17 guest 的图形/内核要求可能还需要更新宿主侧。
