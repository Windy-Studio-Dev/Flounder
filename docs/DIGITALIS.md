# DigitalisX64 转译层（源码构建）

Flounder 用 [DigitalisX64](https://github.com/DigitalisX64) 提供的 **开源 ARM64 → x86_64 转译层**
替换原来的闭源方案（Intel houdini、Google libndk_translation）。它基于 AOSP 的
**Berberis** 框架，给 arm64-v8a 应用在 x86_64 guest 上提供运行能力。

## 接入方式（源码 + Teto 补丁）

1. **源码**：`local_manifests/flounder.xml` 把 AOSP 的
   `platform/frameworks/libs/binary_translation` 替换为 DigitalisX64 的
   `platform_frameworks_libs_binary_translation`（`android17` 分支，对应
   `android17-release`）。`scripts/sync.sh` 在 `repo sync` 后安装该 local manifest。
   同步后树内是完整的 Digitalis 源码（含 `enable_arm64_to_x86_64.mk`、
   `berberis_config.mk`、`Android.bp` 等）。

2. **Teto 补丁**：`patches/teto/` 保存从 [Teto](https://github.com/denialwm/teto)
   提取的 6 个补丁；`scripts/sync.sh` 在同步后自动按顺序 `git apply`
   （已应用的用 `git apply --reverse --check` 识别并跳过，重跑安全）。其中：
   - `01-Digitalis-Preserve-Android-memory-reservations.patch` 已按 Digitalis
     `android17` 重构后的目录与 `kDisableIrCheck` / `kGlibcHostThreadIdHandoff`
     之后的上下文**手工移植**，可直接 apply；
   - `02`–`06` 为 Teto 原始补丁，Digitalis 重构了目录（`heavy_optimizer/`、
     `lite_translator/` 等），需要逐个手工移植；未移植前 `sync.sh` 会打印
     `[skip]` 并继续。

3. **产品继承**：`device/windy/flounder/flounder_x86_64.mk` 末尾
   `$(call inherit-product, frameworks/libs/binary_translation/enable_arm64_to_x86_64.mk)`。
   它把 `BERBERIS_PRODUCT_PACKAGES_ARM64_TO_X86_64` 加入 `PRODUCT_PACKAGES`，并设置：

   ```properties
   ro.dalvik.vm.native.bridge=libberberis_arm64.so
   ro.dalvik.vm.isa.arm64=x86_64
   ro.enable.native.bridge.exec=1
   ro.berberis.flags=disable-ir-check
   ```

   继承必须放在产品末尾，才能覆盖 `runtime_libart.mk` 的
   `ro.dalvik.vm.native.bridge?=0`。

4. **Board ABI**：Cuttlefish 的 `vsoc_x86_64/BoardConfig.mk` 已声明
   `TARGET_NATIVE_BRIDGE_ARCH := arm64` / `TARGET_NATIVE_BRIDGE_ABI := arm64-v8a`
   （及 32 位 arm 2nd arch），Flounder 的 `BoardConfig.mk` 直接 include 它，无需重复声明。

5. **依赖项目**：`frameworks/libs/native_bridge_support`（`enable_arm64_to_x86_64.mk`
   会 include 其 `native_bridge_support.mk`）随 AOSP 17 默认 manifest 同步，无需额外声明。

## 备选：预编译 bundle

`scripts/fetch-digitalis.sh` 仍保留，可从 `DigitalisX64/digitalis_prebuilts`
的 GitHub Releases 下载 binary-only bundle 到 `vendor/digitalis/prebuilts/`
（含 `digitalis-prebuilts.mk`、`system/lib64/libberberis_arm64.so` 等，约 7.8 MB）。
这条路径不需要编译 Digitalis 源码，适合快速验证；`easydroid-image-patcher --layer digitalis`
也能把同一份 bundle 直接注入现有 system 镜像。源码构建是 Flounder 的正式路径。

## 校验

```bash
# 源码树里确认是 Digitalis（Berberis）而不是 AOSP 原版
grep -rn 'Digitalis\|libberberis_arm64' frameworks/libs/binary_translation/README.md | head -3
ls frameworks/libs/binary_translation/enable_arm64_to_x86_64.mk

# 补丁 01 是否生效
grep -n 'kAndroidMmapNoreserve' frameworks/libs/binary_translation/base/include/berberis/base/config_globals.h

# 产物里的属性与文件
getprop ro.dalvik.vm.native.bridge     # libberberis_arm64.so
getprop ro.berberis.flags              # disable-ir-check
ls /system/lib64/libberberis_arm64.so /system/etc/init/berberis.rc /system/etc/ld.config.arm64.txt
```

## 与 WindyDroid 的 nativebridge 对比

| 项 | WindyDroid（AOSP 12） | Flounder（AOSP 17） |
| --- | --- | --- |
| 转译库 | `libhoudini.so`（Intel，闭源）或 `libndk_translation.so`（Google，闭源） | `libberberis_arm64.so`（Digitalis，Apache-2.0，源码构建） |
| 代理库 | `libndk_translation_proxy_*` | `libberberis_proxy_*` |
| 执行区 | `exec_region` | `libberberis_exec_region.so` |
| 属性 | `ro.dalvik.vm.native.bridge=libndk_translation.so` / `libhoudini.so` | `ro.dalvik.vm.native.bridge=libberberis_arm64.so` |
| 配置位置 | `/system/lib64/arm64`、`/system/lib/arm`、`/etc/init/armbridge/` | `system/etc/ld.config.arm64.txt`、`system/etc/init/berberis.rc`（源码生成） |

## 注意事项

- **AOSP 版本必须匹配**：Digitalis `android17` 对应 AOSP `android17-release`。
- **Teto 补丁移植状态**：只有 01 已适配 Digitalis 目录结构并验证 `git apply --check`
  通过；02–06 仍是 Teto 原版，编译前若 `sync.sh` 提示 `[skip]` 属预期。
- `berberis.rc` 与 binfmt_misc 规则需要确认在 Cuttlefish 的 init 下能正确挂载
  （P2 阶段实测）。
- 宿主 crosvm 是 AOSP 12 时代适配的；AOSP 17 guest 的图形/内核要求可能还需要更新宿主侧。
