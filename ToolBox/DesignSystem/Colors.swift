import SwiftUI

/// Centralized, semantic color system for Toolbox.
/// Add matching color sets named exactly as below to Assets.xcassets
/// (each with a Light and Dark appearance) so these resolve correctly
/// in both modes. A safe fallback keeps the app compiling and looking
/// reasonable even before the assets are created.
enum AppColors {

    // MARK: - Surfaces
    static let background = resolved(light: .init(red: 0.97, green: 0.97, blue: 0.98, alpha: 1),
                                      dark: .init(red: 0.06, green: 0.06, blue: 0.07, alpha: 1))

    static let card = resolved(light: .white,
                                dark: .init(red: 0.11, green: 0.11, blue: 0.13, alpha: 1))

    static let secondaryCard = resolved(light: .init(red: 0.93, green: 0.93, blue: 0.95, alpha: 1),
                                         dark: .init(red: 0.16, green: 0.16, blue: 0.18, alpha: 1))

    // MARK: - Text
    static var primary: Color {
        isWarmOrganicActive ? WarmOrganicTokens.textPrimary : Color.primary
    }

    static var secondary: Color {
        isWarmOrganicActive ? WarmOrganicTokens.textSecondary : Color.secondary
    }

    static var tertiary: Color {
        isWarmOrganicActive ? WarmOrganicTokens.textSecondary.opacity(0.65) : Color(.tertiaryLabel)
    }

    // MARK: - Brand
    /// Kept intentionally muted — a premium utility app, not a toy.
    static var accent: Color {
        if isWarmOrganicActive {
            return WarmOrganicTokens.heroAccent
        }
        let raw = UserDefaults.standard.string(forKey: PreferenceKey.accentTheme) ?? ""
        return (AppAccentTheme(rawValue: raw) ?? .oceanBlue).color
    }

    static var isWarmOrganicActive: Bool {
        let raw = UserDefaults.standard.string(forKey: PreferenceKey.gradientTheme) ?? AppGradientTheme.warmOrganic.rawValue
        return (AppGradientTheme(rawValue: raw) ?? .warmOrganic) == .warmOrganic
    }

    static var accentSoft: Color { accent.opacity(0.12) }

    // MARK: - Status
    static let success = Color(red: 0.20, green: 0.72, blue: 0.44)
    static let destructive = Color(red: 0.93, green: 0.28, blue: 0.28)
    static let warning = Color(red: 0.95, green: 0.65, blue: 0.15)

    // MARK: - Strokes
    static let separator = Color(.separator)
    static var cardStroke: Color { Color.primary.opacity(0.06) }

    private static func resolved(light: UIColor, dark: UIColor) -> Color {
        Color(uiColor: UIColor { trait in
            trait.userInterfaceStyle == .dark ? dark : light
        })
    }
}

/// Semantic Design Token architecture for the "Warm Organic Craft" theme (`[data-theme="warm-organic"]`).
enum WarmOrganicTokens {
    // Base Canvas & Ink
    static let bgCanvas = Color(red: 0.992, green: 0.965, blue: 0.925)      // #fdf6ec Warm oat/cream
    static let bgSubtle = Color(red: 0.937, green: 0.890, blue: 0.827)      // #efe3d3 Muted sand
    static let textPrimary = Color(red: 0.176, green: 0.141, blue: 0.118)   // #2d241e Warm espresso ink
    static let textSecondary = Color(red: 0.549, green: 0.463, blue: 0.396) // #8c7665 Muted clay subtext

    // Hero Import / Primary Action Card (Terracotta)
    static let heroBg = Color(red: 0.957, green: 0.549, blue: 0.337)        // #f48c56
    static let heroText = Color.white
    static let heroAccent = Color(red: 0.890, green: 0.467, blue: 0.251)    // #e37740
    static let heroBlob = Color(red: 0.969, green: 0.643, blue: 0.471)      // #f7a478

    // Concentric Squircle Radii (Outer = Inner + Padding)
    static let radiusHero: CGFloat = 32
    static let radiusCard: CGFloat = 24
    static let radiusIcon: CGFloat = 16

    struct BotanicalPalette {
        let bg: Color
        let iconBg: Color
        let text: Color
    }

    static let sage = BotanicalPalette(
        bg: Color(red: 0.847, green: 0.910, blue: 0.831),      // #d8e8d4
        iconBg: Color(red: 0.345, green: 0.506, blue: 0.341),  // #588157
        text: Color(red: 0.149, green: 0.235, blue: 0.149)     // #263c26
    )

    static let butter = BotanicalPalette(
        bg: Color(red: 0.988, green: 0.910, blue: 0.698),      // #fce8b2
        iconBg: Color(red: 0.878, green: 0.624, blue: 0.243),  // #e09f3e
        text: Color(red: 0.290, green: 0.208, blue: 0.078)     // #4a3514
    )

    static let lavender = BotanicalPalette(
        bg: Color(red: 0.886, green: 0.875, blue: 0.961),      // #e2dff5
        iconBg: Color(red: 0.427, green: 0.349, blue: 0.478),  // #6d597a
        text: Color(red: 0.184, green: 0.145, blue: 0.220)     // #2f2538
    )

    static let blushClay = BotanicalPalette(
        bg: Color(red: 0.969, green: 0.851, blue: 0.831),      // #f7d9d4
        iconBg: Color(red: 0.784, green: 0.353, blue: 0.325),  // #c85a53
        text: Color(red: 0.290, green: 0.125, blue: 0.114)     // #4a201d
    )

    static let dustySky = BotanicalPalette(
        bg: Color(red: 0.859, green: 0.914, blue: 0.957),      // #dbe9f4
        iconBg: Color(red: 0.290, green: 0.486, blue: 0.608),  // #4a7c9b
        text: Color(red: 0.106, green: 0.196, blue: 0.259)     // #1b3242
    )

    static let allPalettes: [BotanicalPalette] = [sage, butter, lavender, blushClay, dustySky]

    static func palette(for index: Int) -> BotanicalPalette {
        allPalettes[abs(index) % allPalettes.count]
    }

    static func palette(for toolID: ToolID) -> BotanicalPalette {
        switch toolID {
        case .compressImage, .resizeImage:
            return lavender
        case .scanDocument, .qrBarcodeScanner:
            return sage
        case .ocr:
            return blushClay
        case .compressPDF:
            return butter
        }
    }
}

/// Tactile spring press physics (`scale(0.97)`).
struct ScalePressButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.28, dampingFraction: 0.62), value: configuration.isPressed)
    }
}

/// Locks each view subtree to the active theme's color scheme (Light for Warm Craft, Dark for OLED Black).
struct ThemeColorSchemeModifier: ViewModifier {
    @AppStorage(PreferenceKey.gradientTheme) private var gradientRaw = AppGradientTheme.warmOrganic.rawValue

    private var isWarmOrganic: Bool {
        (AppGradientTheme(rawValue: gradientRaw) ?? .warmOrganic) == .warmOrganic
    }

    func body(content: Content) -> some View {
        content
            .environment(\.colorScheme, isWarmOrganic ? .light : .dark)
    }
}

/// Theme-reactive canvas shared across Home, Tools, Files, and operation sheets.
struct AmbientCanvasBackground: View {
    @AppStorage(PreferenceKey.gradientTheme) private var gradientRaw = AppGradientTheme.warmOrganic.rawValue

    private var theme: AppGradientTheme {
        AppGradientTheme(rawValue: gradientRaw) ?? .warmOrganic
    }

    var body: some View {
        Group {
            if theme == .warmOrganic {
                WarmOrganicTokens.bgCanvas
            } else {
                Color.black
            }
        }
        .ignoresSafeArea()
    }
}

/// Shared 120Hz translucent dark glass surface (or warm sand surface in Warm Organic mode).
struct TranslucentGlassCardModifier: ViewModifier {
    @AppStorage(PreferenceKey.gradientTheme) private var gradientRaw = AppGradientTheme.warmOrganic.rawValue
    var cornerRadius: CGFloat = 20

    private var isWarmOrganic: Bool {
        gradientRaw == AppGradientTheme.warmOrganic.rawValue
    }

    func body(content: Content) -> some View {
        if isWarmOrganic {
            content
                .background(
                    WarmOrganicTokens.bgSubtle,
                    in: RoundedRectangle(cornerRadius: max(cornerRadius, WarmOrganicTokens.radiusCard), style: .continuous)
                )
        } else {
            content
                .background {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(.ultraThinMaterial)
                        .overlay {
                            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                                .fill(Color.white.opacity(0.04))
                        }
                }
                .overlay {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [Color.white.opacity(0.20), Color.white.opacity(0.05)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                }
        }
    }
}

/// Reusable filter pill: Liquid Glass in dark themes, warm sand/espresso pill in Warm Organic.
struct LiquidGlassFilterChip: View {
    @AppStorage(PreferenceKey.gradientTheme) private var gradientRaw = AppGradientTheme.warmOrganic.rawValue
    let title: String
    let isSelected: Bool
    var icon: String? = nil
    let action: () -> Void

    private var isWarmOrganic: Bool {
        gradientRaw == AppGradientTheme.warmOrganic.rawValue
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let icon {
                    Image(systemName: icon)
                        .font(.system(size: 12, weight: .semibold))
                }
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)
            }
            .foregroundStyle(foregroundColor)
            .padding(.horizontal, 14)
            .frame(height: 34)
            .modifier(FilterChipGlassModifier(isSelected: isSelected, isWarmOrganic: isWarmOrganic))
        }
        .buttonStyle(ScalePressButtonStyle())
    }

    private var foregroundColor: Color {
        if isWarmOrganic {
            return isSelected ? WarmOrganicTokens.bgCanvas : WarmOrganicTokens.textPrimary
        }
        return isSelected ? Color.white : Color.white.opacity(0.75)
    }
}

private struct FilterChipGlassModifier: ViewModifier {
    let isSelected: Bool
    let isWarmOrganic: Bool

    func body(content: Content) -> some View {
        if isWarmOrganic {
            content
                .background(
                    Capsule().fill(isSelected ? WarmOrganicTokens.textPrimary : WarmOrganicTokens.bgSubtle)
                )
        } else if #available(iOS 26.0, *) {
            content
                .glassEffect(
                    isSelected ? .regular.tint(AppColors.accent).interactive() : .regular.interactive(),
                    in: .capsule
                )
        } else {
            content
                .background(
                    Capsule().fill(isSelected ? AppColors.accent.opacity(0.85) : Color.white.opacity(0.08))
                )
                .overlay {
                    Capsule().strokeBorder(Color.white.opacity(isSelected ? 0.25 : 0.12), lineWidth: 1)
                }
        }
    }
}
