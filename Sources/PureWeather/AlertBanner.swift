import SwiftUI
import PureWeatherCore

/// 气象预警横幅。有预警时置顶，颜色跟随预警等级。
struct AlertBanner: View {
    let alert: WeatherAlert
    var extraCount: Int = 0

    private var accent: Color {
        switch alert.colorCode?.lowercased() {
        case "blue": Color(red: 0.45, green: 0.70, blue: 1.0)
        case "yellow": Color(red: 0.99, green: 0.84, blue: 0.36)
        case "amber", "orange": Color(red: 0.99, green: 0.62, blue: 0.31)
        case "red": Color(red: 0.97, green: 0.40, blue: 0.40)
        case "purple": Color(red: 0.82, green: 0.45, blue: 0.78)
        case "black": Color(red: 0.55, green: 0.55, blue: 0.58)
        default: .white.opacity(0.85)
        }
    }

    var body: some View {
        GlassCard {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(accent)
                    .padding(.top, 1)

                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 6) {
                        Text("\(alert.eventName)预警")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(.white)

                        if extraCount > 0 {
                            Text("+\(extraCount)")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(accent)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 1)
                                .background(accent.opacity(0.18), in: Capsule())
                        }
                    }

                    Text(alert.headline)
                        .font(.system(size: 14))
                        .foregroundStyle(.white.opacity(0.82))
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)

                    if let sender = alert.sender, !sender.isEmpty {
                        Text(sender)
                            .font(.system(size: 12))
                            .foregroundStyle(.white.opacity(0.5))
                    }
                }

                Spacer(minLength: 0)
            }
        }
    }
}
