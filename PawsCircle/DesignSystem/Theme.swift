import SwiftUI
import UIKit

/// Warm, calm palette and layout constants. This is a trust-and-care app —
/// soft surfaces, generous spacing, dog photos as the hero.
enum PawTheme {

    // MARK: - Layout

    static let corner: CGFloat = 20
    static let smallCorner: CGFloat = 12
    static let spacing: CGFloat = 16

    // MARK: - Surfaces

    /// Warm cream canvas / deep warm charcoal.
    static let background = Color(light: 0xFAF5EE, dark: 0x1B1713)
    static let card = Color(light: 0xFFFFFF, dark: 0x272119)

    // MARK: - Brand & semantics

    /// Terracotta — matches the AccentColor asset.
    static let accent = Color(light: 0xC77A52, dark: 0xE09873)
    /// Sage green: a day someone has confirmed they'll cover.
    static let covered = Color(light: 0x5F8F68, dark: 0x8AB893)
    /// Soft amber: an offer exists but the owner hasn't confirmed.
    static let tentative = Color(light: 0xC28E2E, dark: 0xE0B25E)
    /// Warm coral: a day inside a care period with nobody covering it.
    static let uncovered = Color(light: 0xC2503C, dark: 0xE5806E)

    /// Fill variants for calendar cells.
    static let coveredFill = covered.opacity(0.22)
    static let tentativeFill = tentative.opacity(0.22)
    static let uncoveredFill = uncovered.opacity(0.20)
}

private extension Color {
    /// A dynamic colour from light/dark hex values (0xRRGGBB).
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark ? UIColor(rgb: dark) : UIColor(rgb: light)
        })
    }
}

private extension UIColor {
    convenience init(rgb: UInt32) {
        self.init(
            red: CGFloat((rgb >> 16) & 0xFF) / 255,
            green: CGFloat((rgb >> 8) & 0xFF) / 255,
            blue: CGFloat(rgb & 0xFF) / 255,
            alpha: 1
        )
    }
}

// MARK: - Reusable styling

struct PawCard: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(PawTheme.spacing)
            .background(PawTheme.card, in: RoundedRectangle(cornerRadius: PawTheme.corner, style: .continuous))
    }
}

extension View {
    func pawCard() -> some View {
        modifier(PawCard())
    }
}

struct PawPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .fontDesign(.rounded)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(PawTheme.accent, in: RoundedRectangle(cornerRadius: PawTheme.corner, style: .continuous))
            .opacity(configuration.isPressed ? 0.85 : 1)
            .scaleEffect(configuration.isPressed ? 0.99 : 1)
    }
}

struct PawSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .fontDesign(.rounded)
            .foregroundStyle(PawTheme.accent)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(PawTheme.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: PawTheme.corner, style: .continuous))
            .opacity(configuration.isPressed ? 0.85 : 1)
    }
}

/// Date-range formatting shared across cards, offers, and the rota.
enum PawFormat {
    static func range(_ start: Date, _ end: Date) -> String {
        if Calendar.current.isDate(start, inSameDayAs: end) {
            return start.formatted(.dateTime.day().month().year())
        }
        return "\(start.formatted(.dateTime.day().month())) – \(end.formatted(.dateTime.day().month().year()))"
    }

    static func range(_ range: ClosedRange<Date>) -> String {
        self.range(range.lowerBound, range.upperBound)
    }
}
