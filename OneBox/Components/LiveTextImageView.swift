import SwiftUI
import VisionKit

/// A native SwiftUI view wrapper providing Apple's VisionKit Live Text & Subject Lifting
/// allows users to interact with text, copy codes, and lift subjects directly.
@MainActor
struct LiveTextImageView: UIViewRepresentable {
    let image: UIImage
    var preferredInteractionTypes: ImageAnalysisInteraction.InteractionTypes = [.textSelection, .imageSubject]

    func makeUIView(context: Context) -> UIImageView {
        let imageView = UIImageView()
        imageView.image = image
        imageView.contentMode = .scaleAspectFit
        imageView.isUserInteractionEnabled = true

        let interaction = ImageAnalysisInteraction()
        interaction.preferredInteractionTypes = preferredInteractionTypes
        imageView.addInteraction(interaction)
        context.coordinator.interaction = interaction

        Task {
            await analyze(image: image, interaction: interaction)
        }

        return imageView
    }

    func updateUIView(_ uiView: UIImageView, context: Context) {
        if uiView.image != image {
            uiView.image = image
            if let interaction = context.coordinator.interaction {
                Task {
                    await analyze(image: image, interaction: interaction)
                }
            }
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    final class Coordinator {
        var interaction: ImageAnalysisInteraction?
    }

    private func analyze(image: UIImage, interaction: ImageAnalysisInteraction) async {
        guard ImageAnalyzer.isSupported else { return }
        let analyzer = ImageAnalyzer()
        let configuration = ImageAnalyzer.Configuration([.text, .machineReadableCode])
        do {
            let analysis = try await analyzer.analyze(image, configuration: configuration)
            interaction.analysis = analysis
        } catch {
            // Silently handle analysis failure
        }
    }
}
