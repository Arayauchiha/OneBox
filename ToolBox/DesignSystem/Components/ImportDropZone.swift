import SwiftUI

// MARK: - Glass Modifiers

private struct HeroGlassModifier: ViewModifier {
    var isInteractive: Bool = true
    var isTargeted: Bool = false
    var isWarmOrganic: Bool = false

    func body(content: Content) -> some View {
        if isWarmOrganic {
            content
                .background {
                    ZStack(alignment: .topTrailing) {
                        WarmOrganicTokens.heroBg

                        Circle()
                            .fill(WarmOrganicTokens.heroBlob)
                            .frame(width: 148, height: 148)
                            .offset(x: 38, y: -42)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: WarmOrganicTokens.radiusHero, style: .continuous))
                }
                .overlay {
                    if isTargeted {
                        RoundedRectangle(cornerRadius: WarmOrganicTokens.radiusHero, style: .continuous)
                            .strokeBorder(WarmOrganicTokens.textPrimary, lineWidth: 2)
                    }
                }
        } else if #available(iOS 26.0, *) {
            content
                .glassEffect(
                    isInteractive ? .regular.interactive() : .regular,
                    in: .rect(cornerRadius: 26)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .strokeBorder(
                            isTargeted ? AppColors.accent : Color.clear,
                            lineWidth: isTargeted ? 2 : 0
                        )
                )
        } else {
            content
                .background(
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(.ultraThinMaterial)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .strokeBorder(
                            isTargeted ? AppColors.accent : Color.white.opacity(0.15),
                            lineWidth: isTargeted ? 2 : 1
                        )
                )
        }
    }
}

private struct GlassPillModifier: ViewModifier {
    var isWarmOrganic: Bool = false

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content
                .glassEffect(
                    isWarmOrganic
                        ? .regular.tint(Color.black.opacity(0.06)).interactive()
                        : .regular.interactive(),
                    in: .capsule
                )
        } else if isWarmOrganic {
            content
                .background(Color.white.opacity(0.22), in: Capsule())
        } else {
            content
                .background(Capsule().fill(.ultraThinMaterial))
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.15), lineWidth: 1))
        }
    }
}

private struct GlassCircleModifier: ViewModifier {
    var isInteractive: Bool = true
    var isWarmOrganic: Bool = false

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content
                .glassEffect(
                    isWarmOrganic
                        ? (isInteractive ? .regular.tint(Color.black.opacity(0.06)).interactive() : .regular.tint(Color.black.opacity(0.06)))
                        : (isInteractive ? .regular.interactive() : .regular),
                    in: .circle
                )
        } else if isWarmOrganic {
            content
                .background(WarmOrganicTokens.heroAccent, in: Circle())
        } else {
            content
                .background(Circle().fill(.ultraThinMaterial))
                .overlay(Circle().strokeBorder(Color.white.opacity(0.15), lineWidth: 1))
        }
    }
}

private struct HeroGlassContainerModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: 12) {
                content
            }
        } else {
            content
        }
    }
}

private struct GlassMorphIDModifier: ViewModifier {
    let id: String
    let namespace: Namespace.ID

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.glassEffectID(id, in: namespace)
        } else {
            content
        }
    }
}

// MARK: - ImportDropZone

/// High-craft Hero Import Card on Home.
/// When empty, displays a clean Liquid Glass card that morphs open on tap to reveal
/// 4 import options (Browse Files, Photo Library, Scan Document, Take Photo).
/// When a file is staged, smoothly transitions into a reusable workspace card.
struct ImportDropZone: View {
    var stagedMedia: ImportedMedia? = nil
    var thumbnail: UIImage? = nil
    var thumbnails: [UIImage] = []
    var title: String = ""
    var detail: String = ""
    var isLoading: Bool = false
    var isTargeted: Bool = false
    var isBusy: Bool = false

    var onPhotos: () -> Void
    var onFiles: () -> Void
    var onScanDocument: () -> Void = {}
    var onCamera: () -> Void = {}
    var onAction: (Tool) -> Void
    var onShare: () -> Void
    var onClear: () -> Void

    @AppStorage(PreferenceKey.gradientTheme) private var gradientRaw = AppGradientTheme.warmOrganic.rawValue
    @State private var isExpanded = false
    @State private var pillVisible: [Bool] = [false, false, false, false]
    @State private var morphTask: Task<Void, Never>? = nil
    @State private var activePreviewIndex = 0
    @Namespace private var glassNamespace

    private var isWarmOrganic: Bool {
        gradientRaw == AppGradientTheme.warmOrganic.rawValue
    }

    private var morphAnimation: Animation {
        .spring(response: 0.46, dampingFraction: 0.84)
    }

    var body: some View {
        Group {
            if let stagedMedia {
                stagedWorkspaceCard(media: stagedMedia)
            } else {
                heroEmptyCard
            }
        }
        .animation(.snappy, value: stagedMedia != nil)
        .onChange(of: stagedMedia?.id) { _, _ in
            activePreviewIndex = 0
        }
        .onChange(of: stagedMedia != nil) { _, hasMedia in
            if hasMedia {
                collapseImmediately()
            }
        }
        .onChange(of: isTargeted) { _, targeted in
            if targeted && isExpanded {
                collapseSequentially()
            }
        }
    }

    private func toggleExpanded() {
        if isExpanded {
            collapseSequentially()
        } else {
            expandSequentially()
        }
    }

    private func expandSequentially() {
        morphTask?.cancel()
        withAnimation(morphAnimation) {
            isExpanded = true
        }
        morphTask = Task { @MainActor in
            for i in 0..<4 {
                if i > 0 {
                    try? await Task.sleep(for: .milliseconds(55))
                }
                guard !Task.isCancelled else { return }
                withAnimation(.spring(response: 0.42, dampingFraction: 0.82)) {
                    pillVisible[i] = true
                }
            }
        }
    }

    private func collapseSequentially() {
        morphTask?.cancel()
        morphTask = Task { @MainActor in
            for i in (0..<4).reversed() {
                withAnimation(.easeOut(duration: 0.20)) {
                    pillVisible[i] = false
                }
                if i > 0 {
                    try? await Task.sleep(for: .milliseconds(45))
                }
                guard !Task.isCancelled else { return }
            }
            try? await Task.sleep(for: .milliseconds(60))
            guard !Task.isCancelled else { return }
            withAnimation(morphAnimation) {
                isExpanded = false
            }
        }
    }

    private func collapseImmediately() {
        morphTask?.cancel()
        pillVisible = [false, false, false, false]
        isExpanded = false
    }

    // MARK: - Empty State (Morphing Hero Import Card)

    private var heroEmptyCard: some View {
        ZStack(alignment: .trailing) {
            // Icon + Title + Subtitle smoothly glides from center to left
            VStack(alignment: isExpanded ? .leading : .center, spacing: 12) {
                heroIconBadge

                VStack(alignment: isExpanded ? .leading : .center, spacing: 4) {
                    Text(isTargeted ? "Drop Files Here" : "Import a File")
                        .font(.system(size: 21, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)

                    Text(isTargeted ? "Release to stage" : "Tap to choose or drop")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Color.white.opacity(isWarmOrganic ? 0.85 : 0.65))
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
            }
            .frame(maxWidth: .infinity, alignment: isExpanded ? .leading : .center)
            .padding(.trailing, isExpanded ? 168 : 0)
            .animation(morphAnimation, value: isExpanded)

            // Right-Side Staggered Stream of 4 Import Pills
            if isExpanded || pillVisible.contains(true) {
                VStack(spacing: 8) {
                    if pillVisible[0] {
                        importOptionPill(
                            id: "opt-files",
                            index: 0,
                            title: "Browse Files",
                            icon: "folder.fill",
                            action: onFiles
                        )
                        .transition(pillTransition)
                    }
                    if pillVisible[1] {
                        importOptionPill(
                            id: "opt-photos",
                            index: 1,
                            title: "Photo Library",
                            icon: "photo.on.rectangle",
                            action: onPhotos
                        )
                        .transition(pillTransition)
                    }
                    if pillVisible[2] {
                        importOptionPill(
                            id: "opt-scan",
                            index: 2,
                            title: "Scan Document",
                            icon: "doc.viewfinder",
                            action: onScanDocument
                        )
                        .transition(pillTransition)
                    }
                    if pillVisible[3] {
                        importOptionPill(
                            id: "opt-camera",
                            index: 3,
                            title: "Take Photo",
                            icon: "camera.fill",
                            action: onCamera
                        )
                        .transition(pillTransition)
                    }
                }
                .frame(width: 158)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .frame(minHeight: 204)
        .contentShape(RoundedRectangle(cornerRadius: isWarmOrganic ? WarmOrganicTokens.radiusHero : 26, style: .continuous))
        .onTapGesture {
            guard !isTargeted else { return }
            toggleExpanded()
        }
        .modifier(HeroGlassModifier(isInteractive: !isExpanded, isTargeted: isTargeted, isWarmOrganic: isWarmOrganic))
        .modifier(HeroGlassContainerModifier())
        .accessibilityElement(children: .contain)
        .accessibilityLabel(isExpanded ? "Import options" : "Import a file, tap to show options")
    }

    private var pillTransition: AnyTransition {
        .asymmetric(
            insertion: .move(edge: .trailing)
                .combined(with: .opacity)
                .combined(with: .scale(scale: 0.88, anchor: .trailing)),
            removal: .move(edge: .trailing)
                .combined(with: .opacity)
                .combined(with: .scale(scale: 0.88, anchor: .trailing))
        )
    }

    private var heroIconBadge: some View {
        ZStack {
            Circle()
                .fill(isWarmOrganic ? WarmOrganicTokens.heroAccent : Color.white.opacity(0.06))
                .frame(width: 52, height: 52)

            if isBusy {
                ProgressView()
                    .tint(.white)
            } else {
                Image(systemName: isTargeted ? "arrow.down.doc.fill" : (isWarmOrganic ? "plus" : "doc.badge.plus"))
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(isTargeted && !isWarmOrganic ? AppColors.accent : Color.white)
                    .symbolEffect(.bounce, value: isTargeted)
            }
        }
        .modifier(GlassCircleModifier(isInteractive: false, isWarmOrganic: isWarmOrganic))
        .modifier(GlassMorphIDModifier(id: "hero-icon", namespace: glassNamespace))
    }

    private func importOptionPill(
        id: String,
        index: Int,
        title: String,
        icon: String,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            collapseImmediately()
            action()
        } label: {
            HStack(spacing: 7) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.9))
                    .frame(width: 16)
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.white)
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity)
            .frame(height: 36)
            .modifier(GlassPillModifier(isWarmOrganic: isWarmOrganic))
            .modifier(GlassMorphIDModifier(id: id, namespace: glassNamespace))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Staged State (Staged File Workspace Card)

    private func stagedWorkspaceCard(media: ImportedMedia) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            // Top Header Row: Status Tag & Close Button
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(isWarmOrganic ? Color.white.opacity(0.92) : AppColors.accent)
                    Text("STAGED WORKSPACE")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color.white.opacity(isWarmOrganic ? 0.90 : 0.72))
                        .tracking(1.1)
                }
                .padding(.horizontal, isWarmOrganic ? 10 : 0)
                .padding(.vertical, isWarmOrganic ? 5 : 0)
                .background(
                    isWarmOrganic ? Color.black.opacity(0.10) : Color.clear,
                    in: Capsule()
                )

                Spacer()

                // Clear Button (32pt x 32pt, high-contrast xmark)
                Button {
                    onClear()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color.white.opacity(0.9))
                        .frame(width: 32, height: 32)
                        .modifier(GlassCircleModifier(isWarmOrganic: isWarmOrganic))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear staged file")
            }

            // 2-Column Workspace: Wide Thumbnail + Info + Full-Width Replace (Left) | Vertical Action Stack (Right)
            HStack(alignment: .top, spacing: 14) {
                VStack(alignment: .leading, spacing: 8) {
                    thumbnailView(media: media)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(title.isEmpty ? media.items.first?.name ?? "Imported File" : title)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(Color.white)
                            .lineLimit(1)

                        HStack(spacing: 6) {
                            Text(formatPill(for: media))
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundStyle(isWarmOrganic ? Color.white : AppColors.accent)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(
                                    isWarmOrganic ? Color.black.opacity(0.14) : AppColors.accentSoft,
                                    in: Capsule()
                                )

                            Text(detail.isEmpty ? "Ready" : detail)
                                .font(.system(size: 12, weight: isWarmOrganic ? .medium : .regular))
                                .foregroundStyle(Color.white.opacity(isWarmOrganic ? 0.88 : 0.7))
                                .lineLimit(1)
                        }
                    }

                    // Full-width Replace Menu below info (matches 36pt pill height on right)
                    Menu {
                        Button { onFiles() } label: {
                            Label("Browse Files", systemImage: "folder")
                        }
                        Button { onPhotos() } label: {
                            Label("Photo Library", systemImage: "photo.on.rectangle")
                        }
                        Button { onScanDocument() } label: {
                            Label("Scan Document", systemImage: "doc.viewfinder")
                        }
                        Button { onCamera() } label: {
                            Label("Take Photo", systemImage: "camera")
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.system(size: 12, weight: .semibold))
                            Text("Replace")
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .foregroundStyle(Color.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 36)
                        .modifier(GlassPillModifier(isWarmOrganic: isWarmOrganic))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                // Right Column: Vertical Action Pills Stack
                actionPillsStack(media: media)
                    .frame(width: 158)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .modifier(HeroGlassModifier(isInteractive: false, isTargeted: isTargeted, isWarmOrganic: isWarmOrganic))
        .modifier(HeroGlassContainerModifier())
    }

    private func thumbnailView(media: ImportedMedia) -> some View {
        ZStack(alignment: .bottomTrailing) {
            if thumbnails.count > 1 {
                TabView(selection: $activePreviewIndex) {
                    ForEach(Array(thumbnails.enumerated()), id: \.offset) { index, img in
                        Image(uiImage: img)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(maxWidth: .infinity)
                            .frame(height: 86)
                            .clipped()
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .frame(maxWidth: .infinity)
                .frame(height: 86)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            } else if let displayImage = thumbnails.first ?? thumbnail {
                Image(uiImage: displayImage)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(maxWidth: .infinity)
                    .frame(height: 86)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(isWarmOrganic ? Color.black.opacity(0.12) : AppColors.accentSoft)
                        .frame(maxWidth: .infinity)
                        .frame(height: 86)
                    if isLoading {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: media.kind == .pdf ? "doc.fill" : "photo.fill")
                            .font(.system(size: 28, weight: .medium))
                            .foregroundStyle(isWarmOrganic ? Color.white : AppColors.accent)
                    }
                }
            }

            if media.items.count > 1 {
                let current = min(activePreviewIndex + 1, media.items.count)
                Text("\(current)/\(media.items.count)")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Color.black.opacity(0.45), in: Capsule())
                    .padding(6)
                    .allowsHitTesting(false)
            }
        }
    }

    // MARK: - Smart Action Pills (Vertical Stack)

    private func actionPillsStack(media: ImportedMedia) -> some View {
        VStack(spacing: 8) {
            switch media.kind {
            case .pdf:
                if let compressTool = Tool.all.first(where: { $0.id == .compressPDF }) {
                    actionButton(tool: compressTool, title: "Compress PDF", icon: "doc.badge.arrow.up.fill")
                }
                if let ocrTool = Tool.all.first(where: { $0.id == .ocr }) {
                    actionButton(tool: ocrTool, title: "Extract Text", icon: "text.viewfinder")
                }
                shareButton

            case .image:
                if let compressTool = Tool.all.first(where: { $0.id == .compressImage }) {
                    actionButton(tool: compressTool, title: "Compress Image", icon: "photo.badge.arrow.down.fill")
                }
                if let resizeTool = Tool.all.first(where: { $0.id == .resizeImage }) {
                    actionButton(tool: resizeTool, title: "Resize Image", icon: "arrow.up.left.and.arrow.down.right")
                }
                if let ocrTool = Tool.all.first(where: { $0.id == .ocr }) {
                    actionButton(tool: ocrTool, title: "Extract Text", icon: "text.viewfinder")
                }
                shareButton
            }
        }
    }

    private func actionButton(tool: Tool, title: String, icon: String) -> some View {
        Button {
            onAction(tool)
        } label: {
            HStack(spacing: 7) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(isWarmOrganic ? Color.white : AppColors.accent)
                    .frame(width: 16)
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.white)
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity)
            .frame(height: 36)
            .modifier(GlassPillModifier(isWarmOrganic: isWarmOrganic))
        }
        .buttonStyle(.plain)
    }

    private var shareButton: some View {
        Button {
            onShare()
        } label: {
            HStack(spacing: 7) {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(isWarmOrganic ? Color.white : AppColors.accent)
                    .frame(width: 16)
                Text("Share")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.white)
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity)
            .frame(height: 36)
            .modifier(GlassPillModifier(isWarmOrganic: isWarmOrganic))
        }
        .buttonStyle(.plain)
    }

    private func formatPill(for media: ImportedMedia) -> String {
        switch media.kind {
        case .pdf:
            return "PDF"
        case .image:
            if media.items.count > 1 {
                return "\(media.items.count) PHOTOS"
            } else if let ext = media.items.first?.url.pathExtension.uppercased(), !ext.isEmpty {
                return ext
            } else {
                return "IMG"
            }
        }
    }
}

// MARK: - Previews

#Preview("Empty State") {
    ZStack(alignment: .top) {
        Color.black.ignoresSafeArea()

        RadialGradient(
            colors: [
                Color(red: 0.0, green: 0.63, blue: 0.61).opacity(0.40),
                Color(red: 0.12, green: 0.13, blue: 1.0).opacity(0.22),
                Color.black
            ],
            center: .top,
            startRadius: 10,
            endRadius: 320
        )
        .frame(height: 320)
        .ignoresSafeArea(edges: .top)

        VStack {
            ImportDropZone(
                onPhotos: {},
                onFiles: {},
                onScanDocument: {},
                onCamera: {},
                onAction: { _ in },
                onShare: {},
                onClear: {}
            )
            .padding(16)
            Spacer()
        }
    }
}
