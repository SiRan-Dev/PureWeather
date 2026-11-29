# PureWeather

一款为 iOS 打造的天气应用，带 AI 天气助手。

**无内购 · 无广告 · 开源**

---

## 它和别的天气 App 有什么不同

大多数天气 App 把 14 项数据平铺给你，看完还得自己判断今天穿什么、要不要带伞。

PureWeather 先给结论，再给依据：

- 打开就看到一句人话建议：**「早晚微凉，薄外套 + 长裤，不用带伞」**
- 穿衣、降水、出行三个问题，点一下就有答案
- AI 助手可以追问，也可以用本地规则引擎离线回答
- 卡片按「现在 → 今天 → 未来 → 环境」分组，不是一长串

## 特性

- 🌤 和风天气数据（实况 / 24 小时 / 7 天 / 预警 / 空气质量 / 生活指数 / 分钟级降水）
- 🌏 Open-Meteo 兜底，不配 API Key 也能用
- 🤖 AI 助手，支持任意 OpenAI 兼容接口（DeepSeek / Kimi / 智谱 / OpenAI / OpenRouter）
- 👕 分时段穿搭建议
- ☔️ 未来 2 小时分钟级降水
- 🎨 随天气和昼夜变化的动态渐变背景
- 📱 多城市管理

## 技术栈

| | |
| --- | --- |
| 语言 | Swift 6 |
| UI | SwiftUI（`@Observable`）+ Liquid Glass |
| 最低版本 | iOS 26 |
| 图表 | Swift Charts |
| 定位 | CoreLocation |
| 存储 | Codable + JSON（SwiftData 在当前工具链不可用） |
| 构建 | [xtool](https://github.com/xtool-org/xtool) on WSL2，不需要 Mac |

## 文档

| 文档 | 内容 |
| --- | --- |
| [docs/01-可行性报告.md](docs/01-可行性报告.md) | 环境实测、框架可用性、数据源额度、能力边界 |
| [docs/02-产品规划.md](docs/02-产品规划.md) | 产品定位、天气页卡片排序、AI 助手设计 |
| [docs/03-技术方案.md](docs/03-技术方案.md) | 模块划分、数据模型、网络层、状态管理、测试 |
| [docs/04-开发路线图.md](docs/04-开发路线图.md) | 里程碑、验收标准、待确认事项 |
| [docs/xtool-官方工作流.md](docs/xtool-官方工作流.md) | xtool 项目结构、配置、扩展、设备管理 |
| [docs/xtool-WSL-安装指南.md](docs/xtool-WSL-安装指南.md) | Windows + WSL 环境搭建全过程 |

## 和风天气配置

1. 在[控制台](https://console.qweather.com)创建项目，记下 **API Host**
2. 创建凭据时选 **「指定 API」**，只勾选这些：

   | 勾选 | 用途 |
   | --- | --- |
   | 天气预报 | 实况、逐小时、逐日 |
   | 分钟级降水 | 未来 2 小时降水 |
   | 预警 | 气象灾害预警 |
   | 空气质量 | AQI |
   | 天气指数 | 穿衣、运动等生活指数 |
   | GeoAPI | 城市搜索 |

   **不要勾选**：热带气旋、海洋、太阳辐照。这三项**不提供免费额度**，每次请求都会产生费用，跟「超额才收费」不是一回事。

3. 认证方式推荐 **JWT**：2027 年 1 月起 API Key 每天限 1000 次，JWT 不限额。App 内可以直接生成密钥对，把公钥粘到控制台即可。

## 数据来源

- [和风天气](https://www.qweather.com/) — 主数据源
- [Open-Meteo](https://open-meteo.com/) — 兜底数据源（CC BY 4.0）
- [彩云天气](https://caiyunapp.com/) — 可选，降水文案补充

## 开源协议

MIT
