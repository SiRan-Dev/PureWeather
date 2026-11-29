# Apple Weather 排版规格（对照用）

> 依据：iOS 27 Apple Weather 实机截图（`reference/apple-weather-ios27-*.jpg`）
> 用途：PureWeather 的视觉基准。改动 UI 前先对一遍这张表。

## 一、Hero 区

```
        New York          ← 34pt regular
          76°             ← 96pt thin
         Sunny            ← 20pt regular
        H:77° L:59°       ← 20pt regular, 白色 72%
```

| 元素 | 字号 | 字重 | 颜色 |
| --- | --- | --- | --- |
| 城市名 | 34 | regular | 白 |
| 温度 | 96 | thin | 白 |
| 天气描述 | 20 | regular | 白 |
| 高低温 | 20 | regular | 白 72% |

垂直间距几乎为零：温度用负 padding 压掉行高空白（约 -14）。
整个 Hero 居中，距安全区顶部约 8–12pt。

## 二、卡片

| 属性 | 值 |
| --- | --- |
| 圆角 | 24（continuous） |
| 内边距 | 14–16 |
| 卡片间距 | 12 |
| 页面左右边距 | 16 |
| 背景 | 半透明白 + 模糊（iOS 27 上是 Liquid Glass 体系） |

## 三、卡片内部

| 元素 | 字号 | 字重 | 颜色 |
| --- | --- | --- | --- |
| 卡片标题 | 17 | semibold | 白 |
| 卡片副标题 | 13 | regular | 白 55% |
| 正文行 | 17 | regular | 白 |
| 行标题（日期） | 20 | regular | 白 |
| 行数值 | 20 | regular | 白 |
| 指标数值（大） | 28–30 | regular | 白 |
| 辅助说明 | 13 | regular | 白 55% |
| 降水概率 | 13 | semibold | 亮蓝 `#8CDCFF` |

**重要**：卡片标题是 **17pt semibold、正常大小写**，不是小号全大写。这一点最容易被做错。

## 四、行高

| 列表 | 行高 |
| --- | --- |
| 7 天预报 | 约 50 |
| 逐小时（横向） | 列宽 64 |
| 指标卡 | 高约 96 |

## 五、iOS 27 的 Highlights

Apple 在温度下方新增了一个 Highlights 卡片，结构是：

```
Highlights              ← 17pt semibold
☁️  Chance of brief light rain from 9 pm through 10 pm.
🌡️  The high temperature will be above normal tomorrow.
```

每条 = 16–17pt 图标 + 17pt 文字。**PureWeather 的「天气建议」卡直接对齐这个结构**，只是内容换成 AI 生成的分时段建议。

## 六、iOS 27 的 Liquid Glass 透明度

Apple 在系统设置里加了一个滑块（ultra clear ↔ fully tinted），作用于**所有** Liquid Glass 元素。

App 端的正确做法：

- 一律用标准 `.glassEffect(.regular)`，**不要**自己加 tint、不要用自定义半透明背景替代
- 不要尝试读取这个设置（没有公开 API），系统会自动应用到玻璃上
- 文字保持纯白，让玻璃自带的 vibrancy 处理对比度

## 七、哪些学、哪些不学

**学**：字号、字重、间距、圆角、行高、卡片内边距、信息层级。
**不学**：卡片材质。

Apple Weather 的卡片其实是「半透明白 + 模糊」，整页里只有底部那三个浮动按钮是真正的 Liquid Glass。

本项目**所有卡片都用 Liquid Glass**（`.glassEffect(.regular, in: ...)`），这是用户的硬性要求，不要用 Apple 的卡片材质当借口退回 material。

## 八、不要照搬的部分

排版规格照搬，**信息架构不照搬**：

| Apple | PureWeather |
| --- | --- |
| 逐小时 → 10 天 → 地图 → AQI... 平铺 | 按 NOW / TODAY / OUTLOOK / ENVIRONMENT 分组 |
| 无穿衣建议 | 独立穿搭卡 |
| 日出日落单独一张 | 合并进「一日时间线」 |
| 无 AI 摘要 | 天气建议卡放在 Hero 正下方 |
