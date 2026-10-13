import SwiftUI

struct FloatingActionCluster: View {
    let operations: [QuickOperation]
    let progress: CGFloat
    let onOperationTap: (QuickOperation) -> Void

    private func itemOffset(index: Int) -> CGSize {
        let spacing: CGFloat = 58
        let start: CGFloat = 10
        let y = -((start + (CGFloat(index) * spacing)) * progress)
        return CGSize(width: 0, height: y)
    }

    private func itemReveal(index: Int) -> CGFloat {
        let threshold = CGFloat(index) * 0.05
        let range = max(1 - threshold, 0.001)
        return min(max((progress - threshold) / range, 0), 1)
    }

    var body: some View {
        clusterContent
            .frame(width: 280, height: 440, alignment: .bottomTrailing)
            .opacity(progress)
    }

    private var clusterContent: some View {
        ZStack(alignment: .bottomTrailing) {
            ForEach(Array(operations.enumerated()), id: \.element.id) { index, operation in
                let offset = itemOffset(index: index)
                let reveal = itemReveal(index: index)

                HStack(spacing: 12) {
                    operationLabel(operation)
                        .opacity(reveal)

                    Button {
                        onOperationTap(operation)
                    } label: {
                        Image(systemName: operation.icon)
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(.primary)
                            .frame(width: 50, height: 50)
                    }
                    .buttonStyle(.plain)
                    .background(.ultraThickMaterial, in: Circle())
                    .overlay(
                        Circle()
                            .stroke(Color.white.opacity(0.16), lineWidth: 1)
                    )
                    .shadow(color: Color.black.opacity(0.18), radius: 8, x: 0, y: 4)
                }
                .offset(offset)
                .scaleEffect(0.75 + (0.25 * reveal), anchor: .bottomTrailing)
                .opacity(reveal)
                .animation(.bouncy(duration: 0.36, extraBounce: 0.05).delay(Double(index) * 0.02), value: progress)
            }
        }
    }

    private func operationLabel(_ operation: QuickOperation) -> some View {
        VStack(alignment: .trailing, spacing: 2) {
            Text(operation.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
            Text(operation.subtitle)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .multilineTextAlignment(.trailing)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(.ultraThickMaterial, in: Capsule())
        .overlay(
            Capsule()
                .stroke(Color.white.opacity(0.16), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.12), radius: 6, x: 0, y: 3)
    }
}