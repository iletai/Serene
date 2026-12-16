import SwiftUI
import VNCalendarDomain
import VNCalendarDesignSystem
import VNCalendarLunar

/// Tết / holiday / giỗ countdowns, each row showing how many days are left.
struct TodayCountdownCard: View {
    let milestones: [UpcomingMilestone]

    var body: some View {
        if !milestones.isEmpty {
            VStack(alignment: .leading, spacing: VNSpacing.sm) {
                VNGroupHeader(String(localized: "today.countdown_header"))

                VNGroupCard {
                    ForEach(Array(milestones.enumerated()), id: \.element.id) { index, milestone in
                        if index > 0 {
                            VNRowDivider(leadingInset: VNSpacing.lg)
                        }
                        row(milestone)
                    }
                }
            }
        }
    }

    private func row(_ milestone: UpcomingMilestone) -> some View {
        VNListRow(
            icon: iconName(milestone.kind),
            iconTint: iconTint(milestone.kind),
            title: milestone.title,
            subtitle: milestone.lunarDate.flatMap(lunarLabel),
            showsChevron: false
        ) {
            Text(dayText(milestone.daysUntil))
                .font(.vnDisplay(.caption, weight: .semibold))
                .monospacedDigit()
                .foregroundColor(.vnAccentDeepPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text("\(milestone.title), \(dayText(milestone.daysUntil))"))
    }

    private func dayText(_ daysUntil: Int) -> String {
        switch daysUntil {
        case ...0: return String(localized: "today.countdown_today")
        case 1: return String(localized: "today.countdown_tomorrow")
        default: return String(format: String(localized: "today.countdown_days"), daysUntil)
        }
    }

    private func lunarLabel(_ lunar: LunarDate) -> String? {
        let names: [LocalizedStringResource] = [
            "today.lunar_month_1", "today.lunar_month_2", "today.lunar_month_3", "today.lunar_month_4",
            "today.lunar_month_5", "today.lunar_month_6", "today.lunar_month_7", "today.lunar_month_8",
            "today.lunar_month_9", "today.lunar_month_10", "today.lunar_month_11", "today.lunar_month_12"
        ]
        guard lunar.month >= 1, lunar.month <= 12 else { return nil }
        let month = String(localized: names[lunar.month - 1]).lowercased()
        return String(format: String(localized: "daydetail.header.lunar_day"), lunar.day, month)
    }

    private func iconName(_ kind: UpcomingMilestone.Kind) -> String {
        switch kind {
        case .tet: return "calendar.badge.clock"
        case .holiday: return "flag.fill"
        case .memorial: return "flame.fill"
        }
    }

    private func iconTint(_ kind: UpcomingMilestone.Kind) -> Color {
        switch kind {
        case .tet: return .vnAccentHeritageRed
        case .holiday: return .vnAccentGoldText
        case .memorial: return .vnAccentDeepPrimary
        }
    }
}
