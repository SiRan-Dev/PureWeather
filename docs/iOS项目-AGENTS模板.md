# iOS 项目 — AI 开发说明

> 给 AI 编码助手读。采用跨工具的 `AGENTS.md` 约定；Claude Code 可以软链接 `CLAUDE.md -> AGENTS.md`。
>
> 这个项目用 **xtool** 在 **Windows + WSL** 上开发 iOS，不需要 Mac，也没有 Xcode。

## 用户情况（重要）

- 用户是入门开发者，对 iOS 开发不熟悉，大部分开发工作会交给 AI 完成。
- 用户使用中文交流。请用中文回答，不要假设用户懂 Xcode、证书、描述文件、bundle ID、SwiftUI 等术语；第一次出现时用一句话解释。
- 用户的环境是 **Windows 11 + WSL2 Ubuntu 24.04**，不是 macOS。不要建议任何需要 Mac 的操作。
- 用户没有 Xcode、没有 iOS Simulator、没有 Interface Builder、没有 Xcode Previews。
- 用户使用免费 Apple ID。签名 7 天过期，bundle ID 可能带 `XTL-xxxx.` 前缀，这是正常的，不是 bug。
- 用户希望尽量少重复解释环境。环境信息以本文件为准，不要每次让用户重新说明。

## 开始工作前

1. 先读本文件。
2. 如果 `docs/xtool-官方工作流.md` 存在，也读一遍。
3. 不确定命令时先 `xtool help`，不要猜。

## 环境与设备连接

- 所有构建命令都在 WSL 的 Ubuntu 里执行，不要在 Windows PowerShell 里构建。
- 项目放在 WSL 家目录（例如 `~/Hello`），不要放在 `/mnt/c` 或 `/mnt/d` 下构建。
- iPhone 通过 USB 连在 Windows 上，Windows 开着 **Apple Devices**。
- WSL 通过 `USBMUXD_SOCKET_ADDRESS=127.0.0.1:27015` 访问设备（已写入 `~/.bashrc`）。
- 不要运行 `usbipd attach`；本项目使用 Apple Devices 中继方案。
- 检查设备：`ideviceinfo | head`；连不上就运行 `~/check-usbmux.sh`。
- 需要 Windows 侧操作时（打开 Apple Devices、插拔 USB），明确告诉用户在 Windows 上做，不要假装你能执行。

## 这个项目的工作流（xtool 官方）

- 新建项目：`xtool new <Name>`（本项目已创建）。
- 构建 + 签名 + 安装到 iPhone：`xtool dev`
- 只构建：`xtool dev build`，输出 `./xtool/<App>.app`
- 输出 ipa：`xtool dev build --ipa`
- 查看设备：`xtool devices`
- 启动已安装的 App：`xtool launch <bundle-id>`
- 卸载：`xtool uninstall <bundle-id>`
- 查看账号 / SDK：`xtool auth status`、`swift sdk list`、`xtool sdk status`
- 不确定命令时：`xtool help` 或 `xtool help dev`，以官方输出为准，不要猜。

## 项目配置（xtool.yml）

- `bundleID`：App 的唯一标识。不要随便改；免费账号安装时 xtool 会自动加前缀。
- `product`：有多个 product 时，指定哪个是主 App。
- `extensions`：App 扩展（Widget 等）。
- `infoPath`：自定义 Info.plist。
- `resources`：直接复制到 `.app` 根目录的文件。
- `iconPath`：App 图标，PNG，建议 1024x1024。
- `entitlementsPath`：权限文件。
- 不确定配置项时，先看官方 Control / Appex 文档或 `Examples/`，不要发明键名。

## 官方参考（优先级最高）

- 项目内的完整工作流：`docs/xtool-官方工作流.md`（如果存在，先读它）。
- 官方示例：`Examples/DemoSimple`（最小项目）、`DemoResources`（资源）、`DemoExtensions`（Widget/扩展）、`DemoTCA`（TCA 集成）。
- 官方文档：Installation、First app、Control、Create App Extensions。
- 遇到 xtool 相关问题，优先查官方 README / Discussions / Issues，不要照搬过时的 CSDN 教程。

## 禁止建议（除非明确说明需要 Mac）

- Xcode、Interface Builder、Storyboard 可视化编辑、Xcode Previews。
- iOS Simulator、`xcrun simctl`。
- fastlane 的 `gym` / `scan` / `deliver` 等依赖 Xcode 的流程。
- Tuist 的 Xcode 工程生成、Xcode Cloud。
- 任何“打开 Xcode 改 signing/team”的步骤。
- 如果某个需求确实只能在 Mac 上完成（例如 App Store 上传、某些 entitlement 调试），请明确告诉用户“这一步需要 Mac 或云端 Mac”，并给出 Windows 上能做的替代方案。

## 开发与验证规则

- 默认按 xtool 官方工作流：SwiftPM + `xtool.yml` + `xtool dev`。不要擅自引入 TCA、Tuist、fastlane 等外部框架或工具，除非用户明确要求。
- 声称完成前，必须实际运行 `xtool dev` 并确认安装成功。
- 构建失败时，读完整输出，自己修代码再跑；不要只把错误贴给用户。
- UI 没有模拟器，只能在真机验证；用 `idevicescreenshot /tmp/screen.png` 截图，或请用户看手机。
- 运行时日志用 `idevicesyslog`。
- 不要为了“架构好看”引入复杂框架；先按官方示例的最简结构做，项目变大再拆模块。
- 不要随意加依赖；加之前确认它支持 iOS 17+，并且不需要 macOS-only 工具。
- 不要改 `xtool.yml` 的 bundleID、不要改签名账号、不要删除 `.bsp/xtool.json`，除非用户明确要求。
- 不要在仓库里写 Apple ID 密码、API Key、token。

## 沟通方式

- 用中文，先给结论，再给步骤。
- 每次只做一件可验证的事；做完告诉用户“改了什么、怎么在手机上验证”。
- 遇到用户不懂的概念，用一句话解释，不要堆术语。
- 需要用户动手时，给一条可直接复制粘贴的命令，并说明在 WSL 还是 PowerShell 执行。
- 不确定需求时，先问一个关键问题，不要自己猜着做一大堆。

## 项目结构

- `Package.swift`：SwiftPM 清单。
- `xtool.yml`：xtool 配置。
- `Sources/<targets>/`：App 代码。
- `Tests/`：单元测试（如果有）。
- `.bsp/xtool.json`：SourceKit-LSP 与 xtool 的集成文件，不要删。

## 已知环境问题

- `libncurses.so.6: cannot open shared object file` → `sudo apt install -y libncurses6`
- `crtbeginS.o` / `cannot find -lgcc` / `libc not found` → `sudo apt install -y build-essential`
- `Executable "zip" is not found` → `sudo apt install -y zip`
- `xtool dev` 卡在 `[Connecting]` → 检查 Apple Devices 中继；不要用 usbipd
- `Could not read file or directory at path '...Xcode.xip'` → `find /mnt/c/Users /mnt/d -maxdepth 4 -iname 'Xcode*.xip*' 2>/dev/null`
- 免费账号 7 天过期 → 重新运行 `xtool dev`
