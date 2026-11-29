import SwiftUI

// MARK: - 排版规格（对照 Apple Weather 实测）

enum Theme {
    // Hero
    static let cityName: Font = .system(size: 34, weight: .regular)
    static let heroTemperature: Font = .system(size: 96, weight: .thin)
    static let heroCondition: Font = .system(size: 20, weight: .regular)
    static let heroRange: Font = .system(size: 20, weight: .regular)

    // 卡片
    static let cardTitle: Font = .system(size: 17, weight: .semibold)
    static let cardSubtitle: Font = .system(size: 13, weight: .regular)
    static let metricCaption: Font = .system(size: 13, weight: .semibold)
    static let metricValue: Font = .system(size: 30, weight: .regular)
    static let metricDetail: Font = .system(size: 14, weight: .regular)

    // 行
    static let rowTitle: Font = .system(size: 20, weight: .regular)
    static let rowValue: Font = .system(size: 20, weight: .regular)
    static let rowSubValue: Font = .system(size: 15, weight: .medium)

    // 通用
    static let body: Font = .system(size: 15, weight: .regular)
    static let caption: Font = .system(size: 13, weight: .regular)
    static let chip: Font = .system(size: 15, weight: .medium)

    /// 卡片圆角
    static let cornerRadius: CGFloat = 24
    /// 卡片之间的间距
    static let cardSpacing: CGFloat = 12
    /// 页面左右边距
    static let pageMargin: CGFloat = 16
}

// MARK: - 分组标题

/// 页面级分组标题。Apple 没有这一层，但我们用它强调「现在 / 今天 / 未来」的时间轴，
/// 所以刻意做得比卡片标题克制：小一号、半透明、不加粗。
struct SectionHeader: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(.white.opacity(0.5))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 6)
            .padding(.top, 10)
            .padding(.bottom, -2)
    }
}

// MARK: - 液态玻璃卡片

/// 全项目统一的卡片容器。所有卡片内容都走这里，保证玻璃材质一致。
/// 不额外 tint，把透明度交给系统设置（iOS 27 的 Liquid Glass 滑块）统一控制。
struct GlassCard<Content: View>: View {
    var padding: CGFloat = 16
    var cornerRadius: CGFloat = Theme.cornerRadius
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassEffect(.regular, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }
}

// MARK: - 卡片标题

/// 卡片内部左上角的标题，例如「未来 24 小时」「今日穿搭」。
struct CardTitle: View {
    let text: String
    var subtitle: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(text)
                .font(Theme.cardTitle)
                .foregroundStyle(.white)
            if let subtitle {
                Text(subtitle)
                    .font(Theme.cardSubtitle)
                    .foregroundStyle(.white.opacity(0.55))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - 液态玻璃胶囊

struct GlassChip<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(.horizontal, 15)
            .padding(.vertical, 10)
            // 不用 .interactive()，它会让内部的 Button 收不到点击
            .glassEffect(.regular, in: Capsule())
    }
}

// MARK: - 玻璃按钮按压反馈

/// 玻璃按钮的按压动画。
///
/// 本来 `.glassEffect(.interactive())` 自带这个效果，但它会吞掉 `Button` 的点击事件，
/// 所以改成自己缩放 + 变暗，效果接近，行为可靠。
struct GlassPressStyle: ButtonStyle {
    var scale: CGFloat = 0.92

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .opacity(configuration.isPressed ? 0.78 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}
