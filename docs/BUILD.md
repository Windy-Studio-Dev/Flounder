# Flounder 构建（远端 Linux 构建机）

AOSP 17 源码树约 200–300 GB，加上 `out/` 需要更多空间；请在**远端服务器**上做，不要在本机 Windows
宿主上构建。宿主只跑 crosvm。

## 构建机要求

- 磁盘：源码 + `out/` ≥ 600 GB
- 内存 ≥ 32 GB，核数越多越快
- 工具：`git`、`repo`（`https://gerrit.googlesource.com/git-repo`）、JDK（AOSP 17 推荐 JDK 21）
- 网络：能访问 `android.googlesource.com`；不通时用 GitHub 镜像（见下）

## 步骤

```bash
git clone https://github.com/Windy-Studio-Dev/Flounder.git
cd Flounder

./scripts/sync.sh                  # repo init android17-release + local manifest + repo sync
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

## 已知坑

- AOSP 17 的 `repo` 需要较新的 git-repo；老 repo 脚本会报分支/提交错误。
- Cuttlefish 的 `kernel.mk` 决定用预编译内核还是源码内核；第一次构建建议先试预编译，快。
- 如果 `m` 失败在 ART/bionic，通常是 JDK 版本或 `Soong` 缓存问题：清理 `out/soong` 后重跑。
