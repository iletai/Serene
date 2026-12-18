import OSLog
import SwiftUI
import VNCalendarDesignSystem

private let appIconLogger = Logger(subsystem: "com.iletai.annien", category: "AppIconPicker")

// MARK: - App icon

/// Alternate Home Screen icons. Names must match ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES in project.yml.
enum AppIconOption: String, CaseIterable, Identifiable {
    case lantern
    case moon = "AppIcon-Moon"
    case calendar = "AppIcon-Calendar"

    var id: String { rawValue }

    /// nil selects the primary AppIcon.
    var alternateIconName: String? { self == .lantern ? nil : rawValue }

    var titleKey: String.LocalizationValue {
        switch self {
        case .lantern: return "settings.app_icon.default"
        case .moon: return "settings.app_icon.moon"
        case .calendar: return "settings.app_icon.calendar"
        }
    }

    var previewImage: String {
        switch self {
        case .lantern: return "IconPreview-Default"
        case .moon: return "IconPreview-Moon"
        case .calendar: return "IconPreview-Calendar"
        }
    }

    static var current: AppIconOption {
        guard let name = UIApplication.shared.alternateIconName else { return .lantern }
        return AppIconOption(rawValue: name) ?? .lantern
    }
}

struct AppIconPickerSection: View {
    @State private var selected: AppIconOption = .current

    var body: some View {
        if UIApplication.shared.supportsAlternateIcons {
            VStack(alignment: .leading, spacing: VNSpacing.sm) {
                VNGroupHeader(String(localized: "settings.app_icon.header"))
                VNGroupCard {
                    ForEach(Array(AppIconOption.allCases.enumerated()), id: \.element.id) { index, option in
                        if index > 0 { VNRowDivider(leadingInset: VNSpacing.cardPadding) }
                        row(option)
                    }
                }
                VNGroupFooter(String(localized: "settings.app_icon.footer"))
            }
        }
    }

    private func row(_ option: AppIconOption) -> some View {
        Button {
            select(option)
        } label: {
            VNListRow(title: String(localized: option.titleKey), showsChevron: false) {
                HStack(spacing: VNSpacing.sm) {
                    if selected == option {
                        Image(systemName: "checkmark")
                            .font(.footnote.weight(.semibold))
                            .foregroundColor(.vnAccentSky)
                            .accessibilityHidden(true)
                    }
                    Image(option.previewImage)
                        .resizable()
                        .frame(width: 40, height: 40)
                        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                        .accessibilityHidden(true)
                }
            }
        }
        .buttonStyle(VNCellPressButtonStyle(pressedScale: 0.98))
        .accessibilityAddTraits(selected == option ? [.isSelected] : [])
    }

    private func select(_ option: AppIconOption) {
        guard option != selected else { return }
        let previous = selected
        selected = option
        Task {
            do {
                try await UIApplication.shared.setAlternateIconName(option.alternateIconName)
            } catch {
                appIconLogger.error("setAlternateIconName failed: \(error.localizedDescription, privacy: .public)")
                selected = previous
            }
        }
    }
}
