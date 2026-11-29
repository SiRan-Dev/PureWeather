# xtool 官方工作流（Windows + WSL 版）

> 依据：xtool 官方文档 **Installation (Linux/Windows)**、**First app** 教程、**Control**、**Create App Extensions**、README 的 CLI 说明，以及官方 `Examples/`。
>
> 本文只采用 xtool 官方指导，不引入外部架构流派。唯一的环境适配是：本机用 **Apple Devices 中继**连接 iPhone（官方 Installation 文档提到 WSL + USBIPD，也提到 iTunes 中继的 workaround，本机采用后者）。

## 0. 官方工作流的范围

xtool 官方定义它能做三件事：

- 把一个 SwiftPM package 构建成 iOS App。
- 签名并安装 iOS App。
- 通过命令行与 Apple Developer Services 交互。

它不负责：

- Xcode IDE、Interface Builder、Storyboard 可视化编辑。
- iOS Simulator（Linux/Windows 上没有）。
- App Store 提交的完整流程（官方文档没有提供完整上架指南）。

项目形态是 **SwiftPM package + `xtool.yml`**，不是 `.xcodeproj`。xtool 2.0 beta 才支持构建 Xcode 工程、热重载和编译 macOS 应用；稳定版 1.24 的工作流以 SwiftPM 为准。

## 1. 一次性环境（官方 Installation）

按官方文档完成一次即可，详细命令见《xtool-WSL-安装指南.md》。检查点：

- WSL2 + Ubuntu 24.04。
- Swift 6.4：`swift --version`。
- `usbmuxd`、`libimobiledevice-utils` 已安装。
- 从 Apple 下载了 Xcode.xip（当前文档要求 Xcode 27.1）。
- `xtool` 已放进 PATH：`xtool --help`。
- 已运行 `xtool setup`，完成登录和 SDK 安装。
- `swift sdk list` 输出 `darwin`。

官方说明：`xtool setup` 等价于 `xtool auth` + `xtool sdk`。认证信息会保存，之后不需要重复登录。

本机连接方式（环境适配）：

- Windows 打开 Apple Devices，USB 连接 iPhone，解锁并信任。
- WSL 设置 `USBMUXD_SOCKET_ADDRESS=127.0.0.1:27015`（镜像网络模式）。
- `ideviceinfo` 能读到设备。

## 2. 新建项目（官方模板）

```bash
cd ~
xtool new Hello
cd Hello
```

官方模板会生成：

```text
Package.swift
xtool.yml
.gitignore
Sources/Hello/HelloApp.swift
Sources/Hello/ContentView.swift
.bsp/xtool.json
```

各文件的官方含义：

- `Package.swift`：SwiftPM 清单。模板是一个 library target，xtool 负责把它打包成 `.app`。
- `xtool.yml`：xtool 的项目配置。最少需要 `bundleID`，默认是 `com.example.Hello`。
- `.bsp/xtool.json`：告诉 IDE 通过 Build Server Protocol 向 xtool 询问构建信息，SourceKit-LSP 靠它提供补全和跳转。不要删。
- `Sources/Hello/`：App 的 Swift 代码。模板使用 SwiftUI。

## 3. 官方开发循环

```bash
cd ~/Hello
xtool dev
```

`xtool dev` 的默认子命令是 `run`：构建 → 签名 → 安装到已连接设备。首次运行会在 iPhone 上要求：

1. 信任此电脑。
2. 打开开发者模式（设置 → 隐私与安全性 → 开发者模式）。
3. 首次启动 App 时，在 设置 → 通用 → VPN 与设备管理 里信任开发者证书。

改代码后再次运行 `xtool dev`，重新构建并安装。

官方提供的 `dev` 子命令：

```bash
xtool dev                  # 默认：构建 + 安装（run）
xtool dev run              # 同上
xtool dev build            # 只构建，输出 ./xtool/Hello.app
xtool dev build --ipa      # 输出 .ipa
xtool dev build --sign     # 构建并签名（需要先 xtool auth）
xtool dev build --configuration release
xtool dev generate-xcode-project   # 生成 Xcode 工程（以后有 Mac 时可用）
xtool dev build-server     # 启动 BSP 构建服务器，供 IDE 使用（需要 Swift 6.4+）
```

官方提示：构建后可以在 `./xtool/Hello.app` 里检查生成的 `Info.plist` 和资源文件。

## 4. xtool.yml 官方配置项

最小配置：

```yaml
version: 1
bundleID: com.example.Hello
```

官方支持的常用键：

```yaml
version: 1
bundleID: com.example.Hello

# 多 product 时，指定哪个是主 App
product: Hello

# App 扩展
extensions:
  - product: HelloWidget
    infoPath: HelloWidget-Info.plist

# 自定义 Info.plist（只写要覆盖/新增的键）
infoPath: path/to/Info.plist

# 直接复制到 .app 根目录的文件
resources:
  - Resources/GoogleServices-Info.plist

# App 图标（PNG，建议 1024x1024）
iconPath: Resources/AppIcon.png

# 权限文件
entitlementsPath: App.entitlements
```

官方注意事项：

- 使用免费 Apple ID 时，xtool 会在签名/安装时给 bundle ID 加前缀，例如 `XTL-1234.com.example.Hello`。这是为了避免不同账号使用同一个 bundle ID 冲突。
- `xtool launch <bundle-id>` 需要填实际安装后的 bundle ID；如果记不清，直接点手机上的 App 图标也可以。
- 部分 entitlement 不支持免费账号，或者需要 Apple 特批；遇到问题按官方文档排查。

## 5. 资源（官方两种方式）

### SwiftPM Resources

适合图片等随 target 走的资源。`Package.swift`：

```swift
targets: [
    .target(
        name: "Hello",
        resources: [.copy("Blob.png")]
    ),
]
```

代码里：

```swift
Image("Blob", bundle: Bundle.module)
```

### 顶层资源

适合必须放在 `.app` 根目录的文件，例如 Firebase 的 `GoogleServices-Info.plist`。`xtool.yml`：

```yaml
resources:
- Resources/GoogleServices-Info.plist
```

文件会被复制到 `Hello.app/GoogleServices-Info.plist`。

### App 图标

```yaml
iconPath: Resources/AppIcon.png
```

官方建议使用 1024x1024 的 PNG。

官方可运行示例：`Examples/DemoResources`。

## 6. App 扩展（官方 Appex 指南）

以 Widget 为例。

### 6.1 在 Package.swift 里增加 product 和 target

```swift
products: [
    .library(name: "Hello", targets: ["Hello"]),
    .library(name: "HelloWidget", targets: ["HelloWidget"]),
],
targets: [
    .target(name: "Hello"),
    .target(name: "HelloWidget"),
]
```

### 6.2 更新 xtool.yml

```yaml
version: 1
bundleID: com.example.Hello
product: Hello
extensions:
  - product: HelloWidget
    infoPath: HelloWidget-Info.plist
```

### 6.3 添加 Info.plist

`HelloWidget-Info.plist`：

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>NSExtension</key>
    <dict>
        <key>NSExtensionPointIdentifier</key>
        <string>com.apple.widgetkit-extension</string>
    </dict>
</dict>
</plist>
```

### 6.4 写扩展代码

官方示例使用 `WidgetKit` + SwiftUI，入口是 `@main struct Bundle: WidgetBundle`。完整代码见官方 `Appex.md` 或 `Examples/DemoExtensions`。

### 6.5 构建

```bash
xtool dev
```

官方说明：ExtensionKit 暂不支持，目前是 Foundation Extension 体系。

## 7. 设备管理（官方 CLI）

```bash
xtool devices                  # 列出设备；默认会等待设备连接
xtool devices --no-wait        # 不等待，立即列出
xtool install path/to/App.ipa  # 安装 ipa/app（需要已登录）
xtool uninstall <bundle-id>    # 卸载
xtool launch <bundle-id> [args...]  # 启动已安装的 App
```

`xtool dev` 本身会自动完成安装，日常一般不需要手动 `install`。

## 8. 编辑器（官方教程）

官方推荐 VS Code + Swift 扩展，并连接到 WSL Remote。

1. Windows 安装 VS Code。
2. 安装 Swift 扩展 `swiftlang.swift-vscode`。
3. 在 Ubuntu 项目目录执行：

```bash
cd ~/Hello
code .
```

4. VS Code 提示在 WSL 里安装扩展时点安装。
5. 项目里的 `.bsp/xtool.json` 会让 SourceKit-LSP 通过 `xtool dev build-server` 获取构建信息，补全、跳转、文档提示可用。

## 9. 官方示例（照着改最快）

仓库 `Examples/` 里的项目既是集成测试 fixture，也是官方示例：

- `DemoSimple`：最小 SwiftPM App。
- `DemoTCA`：集成 Point-Free 的 Composable Architecture。
- `DemoResources`：SwiftPM 资源和顶层资源。
- `DemoExtensions`：App 扩展 / Widget。

运行官方测试脚本：

```bash
./Examples/test.sh --build          # 只构建所有 demo
./Examples/test.sh --run            # 构建并运行
./Examples/test.sh --run DemoSimple # 只跑一个
```

这些示例是官方对“项目应该长什么样”的最直接回答。新建项目后可以对照 `DemoSimple` 的 `Package.swift` 和 `xtool.yml`。

## 10. 日常速查

```bash
# 开发循环
cd ~/Hello
xtool dev

# 只构建 / 出 ipa
xtool dev build
xtool dev build --ipa
xtool dev build --configuration release

# 设备
xtool devices
xtool launch <bundle-id>
xtool uninstall <bundle-id>

# 账号和 SDK
xtool auth status
swift sdk list
xtool sdk status

# 查看帮助
xtool help
xtool help dev
xtool help sdk
```

本机适配的一键命令（不属于 xtool 官方，只是把上面的步骤包起来）：

```bash
iosdev          # 在项目目录里构建 + 安装
iosdev ~/MyApp  # 指定项目
```

## 11. 官方边界与注意事项

- **没有 iOS Simulator**：Linux/Windows 上只能真机。官方工作流不含实时预览；社区有 `peek` 之类的工具，但不在官方指导范围内。
- **没有 Interface Builder**：界面用 SwiftUI 或代码写 UIKit。
- **App Store 上架**：xtool 负责构建、签名、安装；官方文档没有覆盖完整的上架流程。需要上架时，用 App Store Connect API、Transporter 或 macOS CI。
- **免费 Apple ID**：签名 7 天过期，到期重新 `xtool dev`；bundle ID 会被加前缀；部分 entitlement 不可用。
- **xtool 2.0 beta**：支持热重载（目前仅 Simulator，需要 macOS）、构建 Xcode 工程、编译 macOS 应用。稳定版工作流仍以 1.24 + SwiftPM 为准。
- **升级 xtool**：重新下载最新 AppImage 覆盖 `/usr/local/bin/xtool` 即可。
- **项目位置**：放在 WSL 家目录，不要放在 `/mnt/c` 或 `/mnt/d` 下构建。

## 12. 官方文档索引

| 任务 | 官方文档 |
| --- | --- |
| 安装、登录、SDK | Installation (Linux/Windows) |
| 第一个 App、设备信任、编辑器 | First app 教程 |
| bundle ID、Info.plist、资源、图标、entitlements | Control |
| Widget / App 扩展 | Create App Extensions |
| CLI 命令总览 | README |
| 可运行示例 | Examples/ |

---

## Sources

- [xtool README](https://github.com/xtool-org/xtool)
- [Installation (Linux/Windows)](https://xtool.sh/documentation/xtooldocs/installation-linux)
- [First app 教程](https://xtool.sh/tutorials/xtooldocs/first-app)
- [Control：项目结构与资源](https://github.com/xtool-org/xtool/blob/main/Documentation/xtool.docc/Control.md)
- [Create App Extensions](https://github.com/xtool-org/xtool/blob/main/Documentation/xtool.docc/Appex.md)
- [官方 Examples](https://github.com/xtool-org/xtool/tree/main/Examples)
- [DemoTCA 示例](https://github.com/xtool-org/xtool/tree/main/Examples/DemoTCA)
