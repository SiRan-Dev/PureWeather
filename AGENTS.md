# AGENTS.md — PureWeather 开发说明

> 给 AI 编码助手读。用户大部分开发工作交给 AI，所以这份文件的准确度直接影响项目质量。

## 用户与环境

- 用户是中文使用者，**回复和思考过程都用简体中文**。
- 用户对 iOS 开发不熟悉。首次出现的术语（bundle ID、Keychain、Actor、Info.plist）用一句话解释。
- 环境是 **Windows 11 + WSL2 Ubuntu 24.04**，**没有 Mac、没有 Xcode、没有 iOS Simulator、没有 Xcode Previews**。
- 不要建议任何需要 Mac 的操作（fastlane、Tuist、Xcode signing、App Store 上传）。
- 免费 Apple ID，签名 7 天过期，bundle ID 可能带 `XTL-xxxx.` 前缀——正常现象，不是 bug。

## 项目位置

```
源码：~/PureWeather                    （WSL ext4 文件系统）
Windows：\\wsl.localhost\Ubuntu-24.04\home\siran-dev\PureWeather
```

**不要在 `/mnt/c` 或 `/mnt/d` 下构建**，9p 文件系统慢一倍且不稳定。

## 工具链（实测版本）

| | |
| --- | --- |
| Swift | 6.4.3 |
| xtool | 1.24.0 |
| SDK | iPhoneOS27.1.sdk（Xcode 27.1） |
| 编译目标 | arm64-apple-ios26.0 |
| 语言模式 | `-swift-version 6`（**严格并发**） |
| 真机 | iPhone 17 · iOS 27.2.1 |
| 安装后 bundle ID | `XTL-J97SD5RKPJ.com.sirandev.pureweather`（免费账号前缀，正常） |

## 常用命令

```bash
cd ~/PureWeather
xtool dev                  # 构建 + 签名 + 装到手机
xtool dev build            # 只构建
xtool dev build --ipa      # 出 ipa
swift test                 # 跑 PureWeatherCore 单元测试（不需要设备）
ideviceinfo | head         # 检查设备连接
idevicescreenshot /tmp/a.png   # 截图
idevicesyslog              # 日志
```

设备连不上时先确认 Windows 上 Apple Devices 开着、iPhone 已解锁信任，再跑 `~/check-usbmux.sh`。

## Swift 6 严格并发（最容易出错的地方）

编译报错里 90% 是这个。必须遵守：

```swift
// ✅ 所有 @Observable 类都要 @MainActor
@MainActor
@Observable
final class WeatherStore { ... }

// ✅ AppIntent 的静态属性用 let
struct MyIntent: AppIntent {
    static let title: LocalizedStringResource = "..."
    static let openAppWhenRun: Bool = true
}

// ✅ 跨 actor 传递的模型要 Sendable
struct WeatherBundle: Codable, Sendable { ... }

// ✅ 网络在 nonisolated 里跑，回主线程再赋值
nonisolated func fetch() async throws -> WeatherBundle { ... }
```

`Task { await store.load() }` 如果 store 没标 `@MainActor`，会报 `sending 'self.store' risks causing data races`。先检查隔离标注，不要急着加 `@unchecked Sendable`。

## 架构约束

```
Sources/
├── PureWeatherCore/     ← 只依赖 Foundation，禁止 import SwiftUI/UIKit
└── PureWeather/         ← SwiftUI App
```

**为什么拆两个 target**：没有模拟器，UI 只能真机验证。把逻辑放在 Core 里，就能在 Linux 上 `swift test` 秒级验证。一旦 Core 里 import 了 SwiftUI，测试就跑不了了。

### 硬性规范

1. 单文件 ≤ 300 行
2. Store 一律 `@MainActor @Observable`，不用 `ObservableObject` / `@StateObject`
3. 不用单例，依赖从 `App` 注入 `.environment()`
4. 视图不写业务逻辑，Store 不 import SwiftUI
5. **最低支持 iOS 26**，不需要 `if #available`，直接用最新 API
6. 中文文案集中管理，不散落在视图
7. 不加第三方依赖

### 液态玻璃（用户硬性要求）

全项目**统一使用 Liquid Glass 材质**，不允许出现 `.ultraThinMaterial`、`.regularMaterial`、`.background(.gray.opacity(...))` 这类替代方案。

**注意：这一点不参考 Apple Weather。** Apple 的卡片是半透明白 + 模糊，严格说不是液态玻璃，只有底部几个按钮用了。用户明确要求**所有卡片都用液态玻璃**，所以不要拿 Apple 的卡片材质当标准。

```swift
// ✅ 所有卡片
GlassCard { ... }                       // 内部是 .glassEffect(.regular, in: RoundedRectangle(...))

// ✅ 需要染色时
GlassCard(tint: .white.opacity(0.06)) { ... }

// ✅ 胶囊 / 圆形按钮（可交互）
GlassChip { ... }                       // .glassEffect(.regular, in: Capsule())
```

**⚠️ `.interactive()` 的坑**：把它加在 `Button` 的 label 上会**吞掉点击事件**（按钮完全点不动，或需要连点才偶尔响应）。正确写法是把玻璃加在 Button **外层**：

```swift
// ❌ 吞点击
Button { } label: {
    Image(...).glassEffect(.regular.interactive(), in: Circle())
}

// ✅ 保留膨胀动画，点击正常
Button { } label: {
    Image(...).frame(width: 46, height: 46)
}
.glassEffect(.regular.interactive(), in: Circle())
.contentShape(Circle())
```

底部浮层按钮还要配 `.zIndex()`，否则可能被 ScrollView 盖住。

新增卡片一律走 `GlassCard`，不要自己写 `background`。需要新的玻璃形态时，先在 `Theme.swift` 里加组件，再复用。

## 天气页卡片（用户特别在意）

**排版规格以 `docs/reference/Apple-Weather-排版规格.md` 为准**（从 iOS 27 实机截图量出来的）。

最常错的一条：卡片标题是 **17pt semibold、正常大小写**，不是小号全大写。城市名 **34pt regular**，不是小字。

**默认顺序不能照搬 Apple 天气，也不能照搬 Aurora-Weather。**

```
HERO（温度/天气/高低温）
① AI 摘要条 + 三个快捷胶囊
──────── NOW ────────
② 临近降水（无雨折叠）
③ 逐小时
──────── TODAY ────────
④ 今日穿搭
⑤ 一日时间线（日出→最佳出行→日落）
──────── OUTLOOK ────────
⑥ 7 天预报
⑦ 趋势图
──────── ENVIRONMENT ────────
⑧ 2 列网格（AQI / 风 / 湿度 / 气压 / 能见度 / UV）
──────── MORE ────────
⑨ 生活指数
⑩ 天文
```

改动顺序前先看 `docs/02-产品规划.md` 里的设计依据表。分级布局：全宽大卡（①②③⑥）→ 半宽中卡（④⑤⑧）→ 小项。

## 数据源

| | |
| --- | --- |
| 主 | 和风天气（用户自己的 API Host + Key，每月 5 万次免费） |
| 兜 | Open-Meteo（无 Key，保证开源可用） |
| 可选 | 彩云（免费版**拿不到**分钟级降水，适配器写好但默认关闭） |

和风要点：
- Host 必须是用户专属域名 `https://xxxx.qweatherapi.com`，公共域名已停用
- **新版 API 是纬度在前**：`/weather/v1/current/{latitude}/{longitude}`
  （旧版 v7 的 `location=lon,lat` 是经度在前，两套别混）
- 认证：请求头 `X-QW-Api-Key: {key}`，不要和 URL 里的 `key=` 混用
- **坐标系**：和风在中国大陆要求 **GCJ-02**，而 iOS CoreLocation 给的是 **WGS-84**。
  请求前必须用 `CoordinateTransform.wgs84ToGCJ02` 转一次（偏移 300–500m）
- 请求带 `Accept-Encoding: gzip`
- **humidity / probability 都是 0–1 的比例**，不是百分数
- 时间默认 UTC，且**不带秒**（`2026-11-29T06:15Z`），解析前要补 `:00`
- 必须做缓存，否则测试循环会烧光每月 5 万次额度

## 不能用 SwiftData

`@Model` 宏插件在 xtool 里不存在，模型不会获得 `PersistentModel`。用 Codable + JSON 文件，不要尝试绕。

## 验证要求

- 声称完成前必须实际跑 `xtool dev` 并确认安装成功
- 构建失败时读完整错误自己修，不要只把错误贴给用户
- UI 改动要在手机上截图确认（`idevicescreenshot`）
- 纯逻辑改动跑 `swift test`

## 禁止

- 引入 TCA / Tuist / fastlane / 任何需要 Mac 的工具
- 用 SwiftData
- 把项目放到 `/mnt/` 下构建
- 在代码或日志里打印 API Key
- 一次性重写多个文件、大范围改动（旧项目就是这样崩的）
- 照搬 Apple 天气或 Aurora-Weather 的卡片顺序

## 参考

- 本项目文档：`docs/01`–`04`
- xtool 工作流：`docs/xtool-官方工作流.md`
- xtool 官方示例：`Examples/DemoSimple`、`DemoResources`、`DemoExtensions`
- 不确定命令时先 `xtool help`，不要猜
