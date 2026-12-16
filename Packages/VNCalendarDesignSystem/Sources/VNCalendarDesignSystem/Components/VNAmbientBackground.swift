import SwiftUI

/// Ambient artwork behind a screen: one tiled folk motif at two scales plus a soft top glow, so a
/// flat background reads as a scene instead of an empty canvas. Never intercepts touches; the drift
/// is dropped under Reduce Motion. Tiles are template images, so the stroke takes a brand tint.
public struct VNAmbientBackground: View {
    /// Motif family: lịch bloc + sun for the calendar, lotus + incense for giỗ, a sprouting tree for
    /// the gia phả screens.
    public enum Scene: Sendable {
        case calendar
        case memorial
        case family
    }

    public let scene: Scene
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var drifted = false

    public init(scene: Scene) {
        self.scene = scene
    }

    public var body: some View {
        ZStack {
            Color.vnBackgroundPrimary

            tiled(scale: 1.7, tint: fineTint, opacity: isDark ? 0.22 : 0.15)
                .offset(x: drifted ? -14 : 14, y: drifted ? 8 : -8)

            tiled(scale: 1, tint: broadTint, opacity: isDark ? 0.40 : 0.26)
                .offset(y: drifted ? 22 : -22)

            glow
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 38).repeatForever(autoreverses: true)) {
                drifted = true
            }
        }
    }

    /// `scale` > 1 pushes the same tile further away, giving the drift two depths without a second asset.
    private func tiled(scale: CGFloat, tint: Color, opacity: Double) -> some View {
        Color.clear
            .overlay {
                Image(Self.asset(for: scene))
                    .renderingMode(.template)
                    .resizable(resizingMode: .tile)
                    .foregroundStyle(tint)
                    .scaleEffect(scale)
            }
            .opacity(opacity)
            .clipped()
            .allowsHitTesting(false)
    }

    private var glow: some View {
        RadialGradient(
            colors: [
                Color.vnAccentImperialGold.opacity(isDark ? 0.10 : 0.07),
                Color.vnAccentHeritageRed.opacity(isDark ? 0.06 : 0.03),
                .clear
            ],
            center: .top,
            startRadius: 0,
            endRadius: 520
        )
        .allowsHitTesting(false)
    }

    private var isDark: Bool { colorScheme == .dark }

    private var fineTint: Color {
        isDark ? .vnAccentImperialGold : .vnAccentGoldText
    }

    private var broadTint: Color {
        switch scene {
        case .calendar: return .vnAccentHeritageRed
        case .memorial: return isDark ? .vnAccentImperialGold : .vnAccentDeepPrimary
        case .family: return .vnAccentGoldText
        }
    }

    private static func asset(for scene: Scene) -> String {
        switch scene {
        case .calendar: return "Pattern/ambient-calendar"
        case .memorial: return "Pattern/ambient-memorial"
        case .family: return "Pattern/ambient-family"
        }
    }
}

public extension View {
    /// Paints the scene's ambient artwork behind this screen, edge to edge.
    func vnAmbientBackground(_ scene: VNAmbientBackground.Scene) -> some View {
        background(VNAmbientBackground(scene: scene))
    }
}
