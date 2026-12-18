import SwiftUI

/// Tiled folk motif for one scene, meant to be painted *inside* a card and clipped to its shape.
/// Template images take a brand tint; the drift is dropped under Reduce Motion.
public struct VNAmbientArtwork: View {
    /// Motif family: lịch bloc + sun for the calendar, lotus + incense for giỗ, a sprouting tree for
    /// the gia phả screens.
    public enum Scene: Sendable {
        case calendar
        case memorial
        case family
    }

    public let scene: Scene
    public let opacity: Double
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var drifted = false

    public init(scene: Scene, opacity: Double = 0.5) {
        self.scene = scene
        self.opacity = opacity
    }

    public var body: some View {
        ZStack {
            tiled(scale: 1.7, tint: fineTint, opacity: opacity * 0.6)
                .offset(x: drifted ? -14 : 14, y: drifted ? 8 : -8)

            tiled(scale: 1, tint: broadTint, opacity: opacity)
                .offset(y: drifted ? 22 : -22)
        }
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

/// Card paper: the flat surface, a warm gold wash in the bottom-trailing corner, a thin top sheen,
/// and the scene's motif faded out towards the middle so text always sits on clean paper.
public struct VNPaperBackground: View {
    public let paper: Color
    public let paperOpacity: Double
    public let artwork: Bool

    @Environment(\.vnAmbientScene) private var scene
    @Environment(\.colorScheme) private var colorScheme

    /// - Parameters:
    ///   - paper: base surface colour; the wash and sheen are layered on top of it.
    ///   - paperOpacity: below 1 keeps an outer card's paper (and its artwork) visible through this one.
    ///   - artwork: off for nested cards, which would otherwise paint the motif twice.
    public init(paper: Color = Color.vnSurfaceElevated, paperOpacity: Double = 1, artwork: Bool = true) {
        self.paper = paper
        self.paperOpacity = paperOpacity
        self.artwork = artwork
    }

    public var body: some View {
        ZStack {
            paper.opacity(paperOpacity)

            LinearGradient(
                colors: [.clear, Color.vnAccentGoldSurface.opacity(colorScheme == .dark ? 0.16 : 0.55)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            if artwork, let scene {
                // Darker paper makes the same opacity read twice as loud, so the watermark steps down.
                VNAmbientArtwork(scene: scene, opacity: colorScheme == .dark ? 0.07 : 0.10)
                    .mask(
                        // Clear in the middle, painted at the edges: motifs frame the content instead
                        // of competing with numerals.
                        RadialGradient(
                            colors: [.clear, .white],
                            center: .center,
                            startRadius: 40,
                            endRadius: 240
                        )
                    )
            }

            if colorScheme != .dark {
                LinearGradient(colors: [.white.opacity(0.16), .clear], startPoint: .top, endPoint: .bottom)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Paper plus the corner flourish. Use behind a view that clips and strokes itself, or through
/// `.vnPaperCard()`.
public struct VNPaperCardBackground: View {
    public let paper: Color
    public let paperOpacity: Double
    public let artwork: Bool

    @Environment(\.vnAmbientScene) private var scene

    public init(paper: Color = Color.vnBackgroundSecondary, paperOpacity: Double = 1, artwork: Bool = true) {
        self.paper = paper
        self.paperOpacity = paperOpacity
        self.artwork = artwork
    }

    public var body: some View {
        VNPaperBackground(paper: paper, paperOpacity: paperOpacity, artwork: artwork)
            .overlay(alignment: .topTrailing) {
                if artwork, scene != nil {
                    Image("ornament-corner")
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 64, height: 64)
                        .foregroundStyle(Color.vnAccentImperialGold.opacity(0.22))
                        .padding(VNSpacing.xs)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
    }
}

/// Screen backdrop: the flat ground plus a soft top glow. Deliberately no pattern - artwork belongs
/// in the cards, not behind every label.
public struct VNAmbientBackground: View {
    public let scene: VNAmbientArtwork.Scene
    @Environment(\.colorScheme) private var colorScheme

    public init(scene: VNAmbientArtwork.Scene) {
        self.scene = scene
    }

    public var body: some View {
        ZStack {
            Color.vnBackgroundPrimary
            glow
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private var glow: some View {
        RadialGradient(
            colors: [
                Color.vnAccentImperialGold.opacity(colorScheme == .dark ? 0.10 : 0.07),
                Color.vnAccentHeritageRed.opacity(colorScheme == .dark ? 0.06 : 0.03),
                .clear
            ],
            center: .top,
            startRadius: 0,
            endRadius: 520
        )
        .allowsHitTesting(false)
    }
}

private struct VNAmbientSceneKey: EnvironmentKey {
    static let defaultValue: VNAmbientArtwork.Scene? = nil
}

public extension EnvironmentValues {
    /// Motif family for the current tab; cards read it so call sites need no scene argument.
    var vnAmbientScene: VNAmbientArtwork.Scene? {
        get { self[VNAmbientSceneKey.self] }
        set { self[VNAmbientSceneKey.self] = newValue }
    }
}

public extension View {
    /// Paints the scene's screen backdrop behind this screen, edge to edge.
    func vnAmbientBackground(_ scene: VNAmbientArtwork.Scene) -> some View {
        background(VNAmbientBackground(scene: scene))
    }

    /// Declares the motif family every card inside this subtree should use.
    func vnAmbientScene(_ scene: VNAmbientArtwork.Scene?) -> some View {
        environment(\.vnAmbientScene, scene)
    }

    /// Gradient paper + masked motif + corner flourish, for hand-rolled card surfaces that clip and
    /// stroke themselves. Cards built on `VNCard` already get this.
    func vnPaperCard(paperOpacity: Double = 1, artwork: Bool = true) -> some View {
        background { VNPaperCardBackground(paperOpacity: paperOpacity, artwork: artwork) }
    }
}
