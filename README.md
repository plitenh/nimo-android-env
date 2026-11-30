# NIMO Android environment

面向 NIMO 应用调试和 CI 的 Nix Android 开发环境。它提供 JDK 17、Android SDK
36、x86_64 Google APIs 系统镜像、Android emulator、Node.js 22、Bun 与常用
图形/音频运行库。

## 快速开始

```bash
cd ~/w/nimo-android-env
nix develop
```

进入 shell 后，先准备可写 SDK 和 AVD：

```bash
scripts/create-avd.sh
```

然后运行 NIMO 应用：

```bash
MENTRAOS_MOBILE=/path/to/MentraOS/mobile scripts/run-nimo-app.sh
```

如果仓库位于 `~/w/MentraOS/mobile`，也可以直接运行：

```bash
scripts/run-nimo-app.sh
```

## 脚本

- `scripts/ensure-android-sdk.sh`
  - 把 Nix 只读 SDK 复制到 `.android-sdk/`
  - 安装项目需要的 platform/build-tools/NDK/CMake/emulator/system image
  - 输出可写 `ANDROID_SDK_ROOT`

- `scripts/create-avd.sh`
  - 创建默认 AVD：`nimo_api36`
  - 可通过 `AVD_NAME` 覆盖名称

- `scripts/start-emulator.sh`
  - 启动已创建的 AVD 并等待 `sys.boot_completed`
  - 无 KVM 时使用软件渲染；日志写入 `/tmp/nimo-emulator.log`

- `scripts/run-nimo-app.sh`
  - 进入 `MENTRAOS_MOBILE`
  - 执行 `bun install` 和 `bun android`
  - 可传入 Android/Gradle 需要的环境变量

## 环境变量

| 变量 | 默认值 | 说明 |
|------|--------|------|
| `AVD_NAME` | `nimo_api36` | AVD 名称 |
| `MENTRAOS_MOBILE` | `~/w/MentraOS/mobile` | NIMO 应用目录 |
| `MAPBOX_DOWNLOADS_TOKEN` | 空 | 构建 Mapbox 依赖时如需要 |
| `ANDROID_SDK_ROOT` | `.android-sdk` | 可写 SDK 根目录 |

## 注意事项

- Nix Android SDK 默认只读，脚本会复制到仓库本地 `.android-sdk/`。
- 首次运行会下载 NDK 27.1.12297006 和 Android 36 系统镜像，耗时较长。
- Android emulator 依赖 `/dev/kvm`；无 KVM 时 emulator 会退化为软件模式，速度较慢。
