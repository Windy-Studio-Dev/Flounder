# Flounder 构建（远端 Linux 构建机）

AOSP 17 源码树约 200–300 GB，加上 `out/` 需要更多空间；请在**远端服务器**上做，不要在本机 Windows
宿主上构建。宿主只跑 crosvm。

## 构建机要求

- 磁盘：源码 + `out/` ≥ 600 GB
- 内存 ≥ 32 GB，核数越多越快
- 工具：`git`、`repo`（`https://gerrit.googlesource.com/git-repo`）、JDK（AOSP 17 推荐 JDK 21）
- Debian/Ubuntu 构建依赖（AOSP 官方清单）：`gperf`、`pkg-config`、`file`、`zstd`、`libxml2-utils`、
  `xsltproc`、`fontconfig`、`libx11-dev`、`libreadline-dev`、`libgl1-mesa-dev`、`gcc-multilib`、
  `g++-multilib`、`lib32z1-dev`、`libc6-dev-i386`、`lib32ncurses-dev`、`x11proto-core-dev`、
  `lz4`、`cpio`、`kmod`、`bc`、`bison`、`flex`、`rsync`、`unzip`、`zip`、`curl`、`libssl-dev`、
  `libelf-dev`、`libncurses-dev`、`zlib1g-dev`、`build-essential`、`python3`。
  **注意**：Ubuntu 26.04+ / Debian 13 没有 `liblz4-tool` 这个包名，批量 `apt-get install` 会整批失败，
  需逐个安装或去掉该包名（用 `lz4` 代替）。
- 网络：能访问 `android.googlesource.com`；不通时用 GitHub 镜像（见下）

## 编译前排查（先跑一遍，省得编到一半失败）

`./scripts/preflight.sh` 会在几秒内检查下面这些之前踩过的坑，任何一项不过就先修再编。

1. **apt 依赖整批失败**：`liblz4-tool` 在新发行版不存在，会让一条 `apt-get install` 全部失败；
   改逐个装，`scripts/preflight.sh` 会列出缺失的包。
2. **`ulimit -n` 太小**：默认 1024 时 soong/ninja 会报 `too many open files`；建议
   `ulimit -n 65536`（`preflight.sh` 会提示）。
3. **JVM 内存**：`java -Xmx` 默认上限过大可能 OOM；可用 `ANDROID_JAVA_TOOLCHAIN_MEM_OPTIONS` 控制，
   或在内存紧张时设 `-Xmx4g`。
4. **并行度**：48 核 / 47 GB 建议 `m -j24`～`-j32`（每个 clang 进程约 1 GB，`-j48` 易 OOM）；
   `JOBS` 环境变量可覆盖 `scripts/build.sh` 的并行度。
5. **`repo sync` 被 429 限流**：`android.googlesource.com` 会返回 429 / TLS 断流，repo 会自动重试；
   若反复失败可降 `-j4` 或改用镜像（见下）。
6. **AOSP 17 源码依赖完整性**：Digitalis 的 `enable_arm64_to_x86_64.mk` 需要
   `frameworks/libs/native_bridge_support`（AOSP 默认 manifest 已含）；设备树里
   `device/google/cuttlefish` 不能裁剪，否则 soong 会报模块依赖缺失。
7. **Digitalis 源码 vs 预编译**：设备树末尾继承的是**源码** `enable_arm64_to_x86_64.mk`；
   若树里 `frameworks/libs/binary_translation` 还是 AOSP 原版（没被 local manifest 替换），
   会出现属性/模块缺失。`preflight.sh` 会检查它是 Digitalis。
8. **Teto 补丁**：`patches/teto/01-*` 已适配 Digitalis android17；02–06 是 Teto 原版，未移植前
   `sync.sh` 会 `[skip]`，不影响编译。
9. **soong 路径限制**：模块只能读自己目录内的文件；新增预编译文件要放在对应 `Android.bp` 同级或
   子目录，不要 `../`。
10. **磁盘**：源码 + `out/` 需 ≥ 600 GB；`out/` 本身 60–100 GB。

## 步骤

```bash
git clone https://github.com/Windy-Studio-Dev/Flounder.git
cd Flounder

./scripts/sync.sh                  # repo init android17-release + local manifest + repo sync
./scripts/preflight.sh             # 编译前检查（可选但强烈建议）
./scripts/build.sh                 # lunch flounder_x86_64-trunk_staging-userdebug; m
```

产物：`out/target/product/vsoc_x86_64/*.img`、ramdisk、boot、vbmeta 等。

## 下载经 GitHub 中转

- 源码：默认走 `android.googlesource.com`。若直连受限，用 GitHub 上的 AOSP manifest 镜像：

```bash
AOSP_MANIFEST=https://github.com/<mirror>/platform/manifest AOSP_BRANCH=android17-release ./scripts/sync.sh
```

- 镜像/预编译：全部经本仓库的 GitHub Releases。

```bash
./scripts/publish-artifacts.sh v0.1.0 out/target/product/vsoc_x86_64   # 发布
./scripts/fetch-artifacts.sh  v0.1.0 artifacts                          # 下载
```

（`gh` 需要登录；没有 `gh` 时可用 `GH_TOKEN`。）

## 第一次构建后的检查

1. `lunch flounder_x86_64-trunk_staging-userdebug` 是否可选、`build/` 里出现
   `flounder_x86_64-trunk_staging-userdebug` 组合。
2. `build/make/params.mk` 里 `TARGET_ARCH=x86_64`、`TARGET_NATIVE_BRIDGE_ARCH=arm64`。
3. 产物里没有 `com.google.android.gms` / `libndk_translation` / `libhoudini.so`。
4. 记录 AOSP 与 Digitalis 的实际 sha（发布说明里写）。

## 编译缓存（ccache）与后续增量

`scripts/build.sh` 默认启用 ccache（`USE_CCACHE=0` 可关）：

- Soong 通过 `CC_WRAPPER` 包装 clang/clang++，Make 老模块通过 `CCACHE_EXEC` + `USE_CCACHE`；
  缓存目录 `CCACHE_DIR` 默认是 `$FLOUNDER_SRC/../ccache`（上限 50G）。
- 手动 `m` 时等价环境变量：
  `CCACHE_DIR=... CCACHE_EXEC=/usr/bin/ccache USE_CCACHE=1 CC_WRAPPER=/usr/bin/ccache
  CCACHE_COMPILERCHECK=content CCACHE_SLOPPINESS=time_macros,include_file_mtime,file_macro
  CCACHE_BASEDIR=/ CCACHE_CPP2=true`。
- 首次全量是 miss（只是填缓存），删 `out/`、切分支再切回、换 release 配置时命中才明显；
  日常改一个文件靠 `out/` 增量（ninja/siso 跳过未变动作）。
- 只改 C/C++/Java 源码不会触发 Soong 全树重分析；改 `Android.bp`/产品 `.mk` 会（约 15–20 分钟、40GB+ 内存）。

日常最快流程：

```bash
source build/envsetup.sh && lunch flounder_x86_64-trunk_staging-userdebug
m nothing -j24            # 只验证 bp/mk 改动
m libberberis_arm64 -j24  # 只编改动的模块
m systemimage -j24        # 只打包镜像
```

## 已知坑

- AOSP 17 的 `repo` 需要较新的 git-repo；老 repo 脚本会报分支/提交错误。
- Cuttlefish 的 `kernel.mk` 决定用预编译内核还是源码内核；第一次构建建议先试预编译，快。
- 如果 `m` 失败在 ART/bionic，通常是 JDK 版本或 `Soong` 缓存问题：清理 `out/soong` 后重跑。
- `ulimit -n` 默认 1024 会让 soong/ninja 报 `too many open files`，先 `ulimit -n 65536`。
- 并行度太高会 OOM（`signal: killed`），用 `JOBS=24 ./scripts/build.sh` 降下来。
- `android.googlesource.com` 的 429 限流是偶发的，repo 会自动重试；持续失败再降并发或换镜像。
- AOSP 17 的 `generic_system.mk` 用 `require-artifacts-in-path` 限制 `/system`，`relaxed` 只放宽
  未使用白名单检查：native bridge（Digitalis）的 `/system/lib/arm`、`/system/lib64/arm64` 等
  以及 system 属性必须列入 `flounder_x86_64.mk` 的 `PRODUCT_ARTIFACT_PATH_REQUIREMENT_ALLOWED_LIST`
  / `..._SYSPROP_ALLOWED_LIST`，否则 soong/kati 会报 artifact path requirement 错误。
