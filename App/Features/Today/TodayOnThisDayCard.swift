import SwiftUI
import VNCalendarDomain
import VNCalendarDesignSystem

/// "Ngày này năm xưa": historical and cultural events that happened on today's solar date.
struct TodayOnThisDayCard: View {
    let events: [OnEvent]
    let onSelect: (OnEvent) -> Void

    private var visibleEvents: [OnEvent] {
        Array(events.prefix(2))
    }

    var body: some View {
        if !visibleEvents.isEmpty {
            VStack(alignment: .leading, spacing: VNSpacing.sm) {
                VNGroupHeader(String(localized: "today.onthisday_header"))

                VNGroupCard {
                    ForEach(Array(visibleEvents.enumerated()), id: \.element.id) { index, event in
                        if index > 0 {
                            VNRowDivider(leadingInset: VNSpacing.lg)
                        }
                        Button {
                            onSelect(event)
                        } label: {
                            row(event)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func row(_ event: OnEvent) -> some View {
        HStack(alignment: .top, spacing: VNSpacing.md) {
            Text("\(event.year)")
                .font(.vnDisplay(.caption, weight: .semibold))
                .monospacedDigit()
                .foregroundColor(.vnAccentHeritageRed)
                .frame(minWidth: VNSize.listRowIcon, alignment: .leading)

            Text(event.title)
                .font(.vnDisplay(.subheadline, weight: .medium))
                .foregroundColor(.vnTextPrimary)
                .multilineTextAlignment(.leading)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)

            Image(systemName: "chevron.right")
                .font(.caption2.weight(.semibold))
                .foregroundColor(.vnTextTertiary)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, VNSpacing.lg)
        .padding(.vertical, VNSpacing.md)
        .frame(minHeight: VNSize.listRow)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}
