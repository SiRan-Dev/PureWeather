import SwiftUI

/// AI 建议卡：整页第二个看到的东西，也是和别的天气 App 最大的区别。
/// 结构参照 Apple Weather iOS 27 的「Highlights」：标题 + 若干条「图标 + 一句话」。
struct AISummaryBar: View {
    let headline: String
    let advice: String
    let conditionSymbol: String

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                CardTitle(text: "天气建议")

                row(icon: conditionSymbol, text: headline)
                row(icon: "tshirt.fill", text: advice)
            }
        }
    }

    private func row(icon: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .symbolRenderingMode(.multicolor)
                .frame(width: 22, height: 22, alignment: .center)

            Text(text)
                .font(.system(size: 17, weight: .regular))
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
    }
}

/// 三个快捷场景胶囊（穿衣 / 带伞 / 出行）。
/// 主页不展示，留给 AI 助手页作为快捷提问入口。
struct QuickActionChips: View {
    let onTap: (QuickAction) -> Void

    enum QuickAction: String, CaseIterable, Identifiable {
        case outfit = "穿衣"
        case rain = "带伞"
        case travel = "出行"

        var id: String { rawValue }

        var icon: String {
            switch self {
            case .outfit: "tshirt.fill"
            case .rain: "umbrella.fill"
            case .travel: "figure.walk"
            }
        }
    }

    var body: some View {
        HStack(spacing: 10) {
            ForEach(QuickAction.allCases) { action in
                Button {
                    onTap(action)
                } label: {
                    GlassChip {
                        HStack(spacing: 6) {
                            Image(systemName: action.icon)
                                .font(.system(size: 13, weight: .semibold))
                            Text(action.rawValue)
                                .font(Theme.chip)
                        }
                        .foregroundStyle(.white)
                    }
                }
                .buttonStyle(GlassPressStyle())
            }
            Spacer(minLength: 0)
        }
    }
}
