import SwiftUI
import VNCalendarDesignSystem
import VNCalendarDomain
import VNCalendarLunar

public struct VNYearCalendarView: View {
    public let months: [VNYearMonthModel]
    public let selectedDateKey: DateKey
    public let onSelectMonth: (Int) -> Void
    public let onSelectDay: (DateKey, Date) -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Two columns: at three, each cell is ~12pt wide and two-digit days touch, so the grid reads as
    /// one run of digits. Two keeps seven equal columns legible; XXXL drops to one.
    private var columns: [GridItem] {
        let count = dynamicTypeSize >= .accessibility1 ? 1 : 2
        return Array(repeating: GridItem(.flexible(), spacing: VNSpacing.sm, alignment: .top), count: count)
    }

    public init(
        months: [VNYearMonthModel],
        selectedDateKey: DateKey,
        onSelectMonth: @escaping (Int) -> Void,
        onSelectDay: @escaping (DateKey, Date) -> Void
    ) {
        self.months = months
        self.selectedDateKey = selectedDateKey
        self.onSelectMonth = onSelectMonth
        self.onSelectDay = onSelectDay
    }

    public var body: some View {
        // No ScrollView: the host screen owns the single vertical scroll.
        LazyVGrid(columns: columns, spacing: VNSpacing.md) {
            ForEach(months) { monthModel in
                Button {
                    onSelectMonth(monthModel.month)
                } label: {
                    miniMonthCard(monthModel)
                }
                .buttonStyle(VNCellPressButtonStyle(pressedScale: 0.97))
            }
        }
        .padding(.horizontal, VNSpacing.xl)
        .padding(.vertical, VNSpacing.sm)
        .padding(.bottom, VNSpacing.xl)
    }

    private func miniMonthCard(_ monthModel: VNYearMonthModel) -> some View {
        VStack(alignment: .leading, spacing: VNSpacing.sm) {
            Text(monthModel.monthName)
                .font(.vnDisplay(.footnote, weight: .bold))
                .foregroundColor(.vnTextPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)

            // Fixed 6x7 rows of equal-width cells: a LazyVGrid collapses its flexible columns to
            // intrinsic width here, which ran the numerals together instead of forming a grid.
            VStack(spacing: 1) {
                ForEach(0..<6, id: \.self) { row in
                    HStack(spacing: 0) {
                        ForEach(0..<7, id: \.self) { column in
                            miniDayCell(
                                day: day(at: row * 7 + column, in: monthModel),
                                targetMonth: monthModel.month
                            )
                        }
                    }
                }
            }
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
        }
        .padding(VNSpacing.sm)
        .frame(maxWidth: .infinity, alignment: .leading)
        // Translucent paper keeps the calendar card's artwork a watermark behind the numerals, and
        // gives each month a visible edge so the 2-column grid reads as twelve cards, not one grid.
        .background {
            VNPaperBackground(paper: Color.vnBackgroundSecondary, paperOpacity: 0.92, artwork: false)
        }
        .clipShape(RoundedRectangle(cornerRadius: VNCornerRadius.card))
        .overlay(
            RoundedRectangle(cornerRadius: VNCornerRadius.card)
                .stroke(Color.vnAccentImperialGold.opacity(0.22), lineWidth: VNBorderWidth.hairline)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(monthModel.monthName)
        .accessibilityAddTraits(.isButton)
    }

    /// The model already starts the grid on the Monday of the first week, so index 0 is that Monday.
    private func day(at index: Int, in monthModel: VNYearMonthModel) -> VNCalendarDayModel? {
        monthModel.days.indices.contains(index) ? monthModel.days[index] : nil
    }

    /// Day numeral only: today = gold fill, selected = red fill, memorial = dot. Days outside the month are blank.
    /// Every cell is a zero-ideal-width `Color.clear` with the numeral in an overlay, so the seven
    /// columns split the card width equally instead of sizing to each digit string.
    @ViewBuilder
    private func miniDayCell(day: VNCalendarDayModel?, targetMonth: Int) -> some View {
        let model = (day?.solarMonth == targetMonth) ? day : nil
        let isSelected = model?.dateKey == selectedDateKey
        let hasMemorial = model.map { $0.hasAncestorDeathAnniversary || !$0.anniversaries.isEmpty } ?? false

        Color.clear
            .frame(maxWidth: .infinity, minHeight: 20)
            .background {
                if isSelected {
                    RoundedRectangle(cornerRadius: VNCornerRadius.micro).fill(Color.vnAccentHeritageRed)
                } else if model?.isToday == true {
                    RoundedRectangle(cornerRadius: VNCornerRadius.micro).fill(Color.vnAccentRedSurface)
                }
            }
            .overlay {
                if let model {
                    Text("\(model.solarDay)")
                        .font(.vnDisplay(.caption2, weight: (isSelected || model.isToday) ? .bold : .regular))
                        .monospacedDigit()
                        .foregroundColor(isSelected ? .vnOnAccent : .vnTextPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
            .overlay(alignment: .bottom) {
                if hasMemorial {
                    Circle()
                        .fill(isSelected ? Color.vnOnAccent : Color.vnAccentHeritageRed)
                        .frame(width: 3, height: 3)
                }
            }
    }
}
