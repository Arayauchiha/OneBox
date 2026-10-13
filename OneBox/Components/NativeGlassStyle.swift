import SwiftUI

extension View {
    @ViewBuilder
    func oneBoxGlassCard(cornerRadius: CGFloat = 18, interactive: Bool = false, blurRadius: CGFloat = 0) -> some View {
        // Using native SwiftUI material with opacity to match the old appearance.
        // We keep the stroke from the fallback for consistency.
        self
            .background(.regularMaterial.opacity(0.28), in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(Color.white.opacity(0.04), lineWidth: 1)
            )
            .blur(radius: blurRadius)
    }

    @ViewBuilder
    func oneBoxSecondaryPill(cornerRadius: CGFloat = 999) -> some View {
        self
            .background(.regularMaterial.opacity(0.28), in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(Color.white.opacity(0.04), lineWidth: 1)
            )
    }

    @ViewBuilder
    func oneBoxFloatingButton() -> some View {
        self
            .background(.regularMaterial.opacity(0.28), in: Circle())
            .overlay(
                Circle()
                    .stroke(Color.white.opacity(0.04), lineWidth: 1)
            )
    }
}