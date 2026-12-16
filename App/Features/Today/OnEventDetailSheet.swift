import SwiftUI
import VNCalendarDomain
import VNCalendarDesignSystem

/// Detail sheet for one "ngày này năm xưa" entry.
struct OnEventDetailSheet: View {
    let event: OnEvent

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: VNSpacing.sectionGap) {
                VStack(alignment: .leading, spacing: VNSpacing.xs) {
                    VNChip(categoryTitle, icon: categoryIcon, variant: .heritage)

                    Text(String(format: String(localized: "onevent.detail_year"), event.year))
                        .font(.vnDisplay(.subheadline, weight: .bold))
                        .foregroundColor(.vnAccentHeritageRed)

                    Text(event.title)
                        .font(.vnTitleHero)
                        .foregroundColor(.vnTextPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                        .accessibilityAddTraits(.isHeader)
                }

                VNRowDivider()

                Text(event.body)
                    .font(.vnDisplay(.subheadline))
                    .foregroundColor(.vnTextPrimary)
                    .lineSpacing(VNSpacing.xs)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(VNSpacing.screenMargin)
        }
        .background(Color.vnBackgroundPrimary.ignoresSafeArea())
    }

    private var categoryTitle: String {
        switch event.category {
        case .history: return String(localized: "onevent.category_history")
        case .culture: return String(localized: "onevent.category_culture")
        case .festival: return String(localized: "onevent.category_festival")
        }
    }

    private var categoryIcon: String {
        switch event.category {
        case .history: return "book.closed.fill"
        case .culture: return "sparkles"
        case .festival: return "flag.fill"
        }
    }
}
