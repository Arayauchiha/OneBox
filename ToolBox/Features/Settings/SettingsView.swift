import SwiftUI
import SwiftData
import StoreKit

/// Stage 9: Settings. Appearance and processing defaults take effect
/// immediately and are remembered between launches.
struct SettingsView: View {
    var showsCloseButton: Bool = false

    @AppStorage(PreferenceKey.accentTheme) private var accentRaw = AppAccentTheme.oceanBlue.rawValue
    @AppStorage(PreferenceKey.gradientTheme) private var gradientRaw = AppGradientTheme.warmOrganic.rawValue
    @AppStorage(PreferenceKey.imageQuality) private var imageQuality = AppPreferences.fallbackImageQuality
    @AppStorage(PreferenceKey.pdfCompression) private var pdfCompression: CompressionQuality = .balanced

    @Query private var files: [ProcessedFile]
    @Query private var recentItems: [RecentItem]

    @Environment(\.modelContext) private var modelContext
    @Environment(\.openURL) private var openURL
    @Environment(\.requestReview) private var requestReview
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel = SettingsViewModel()

    var body: some View {
        NavigationStack {
            ZStack {
                AmbientCanvasBackground()

                Form {
                    appearanceSection
                    processingSection
                    privacySection
                    storageSection
                    aboutSection
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("Settings")
            .toolbar {
                if showsCloseButton {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                    }
                }
            }
            .confirmationDialog("Clear recent history?",
                                isPresented: $viewModel.isConfirmingHistory,
                                titleVisibility: .visible) {
                Button("Clear History", role: .destructive) { viewModel.clearRecentHistory(in: modelContext) }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("This empties the Recent list on Home. Your files aren't affected.")
            }
            .confirmationDialog("Delete all generated files?",
                                isPresented: $viewModel.isConfirmingFiles,
                                titleVisibility: .visible) {
                Button("Delete \(files.count) File\(files.count == 1 ? "" : "s")", role: .destructive) {
                    viewModel.clearGeneratedFiles(files, in: modelContext)
                }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("This permanently deletes every file Toolbox created (\(viewModel.totalSizeDescription(of: files))). Files you already shared or saved elsewhere aren't affected. This can't be undone.")
            }
            .alert("Settings", isPresented: Binding(
                get: { viewModel.message != nil },
                set: { if !$0 { viewModel.message = nil } })
            ) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(viewModel.message ?? "")
            }
        }
        .modifier(ThemeColorSchemeModifier())
    }

    // MARK: - Sections

    private var appearanceSection: some View {
        let activeTheme = AppGradientTheme(rawValue: gradientRaw) ?? .warmOrganic

        return Section("App Theme") {
            HStack(spacing: 12) {
                ForEach(AppGradientTheme.allCases) { option in
                    let isSelected = activeTheme == option
                    Button {
                        withAnimation(.snappy) {
                            gradientRaw = option.rawValue
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 10) {
                            ZStack(alignment: .topTrailing) {
                                ZStack(alignment: .top) {
                                    if option == .warmOrganic {
                                        WarmOrganicTokens.bgCanvas
                                        VStack(spacing: 5) {
                                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                                .fill(WarmOrganicTokens.heroBg)
                                                .frame(height: 28)
                                            HStack(spacing: 5) {
                                                RoundedRectangle(cornerRadius: 5, style: .continuous)
                                                    .fill(WarmOrganicTokens.sage.bg)
                                                RoundedRectangle(cornerRadius: 5, style: .continuous)
                                                    .fill(WarmOrganicTokens.butter.bg)
                                            }
                                            .frame(height: 20)
                                        }
                                        .padding(8)
                                    } else {
                                        Color.black
                                        VStack(spacing: 5) {
                                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                                .fill(Color.white.opacity(0.12))
                                                .frame(height: 28)
                                            HStack(spacing: 5) {
                                                RoundedRectangle(cornerRadius: 5, style: .continuous)
                                                    .fill(Color.white.opacity(0.08))
                                                RoundedRectangle(cornerRadius: 5, style: .continuous)
                                                    .fill(Color.white.opacity(0.08))
                                            }
                                            .frame(height: 20)
                                        }
                                        .padding(8)
                                    }
                                }
                                .frame(height: 70)
                                .clipShape(.rect(cornerRadius: 14))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .strokeBorder(
                                            isSelected ? AppColors.accent : Color.primary.opacity(0.14),
                                            lineWidth: isSelected ? 2 : 1
                                        )
                                }

                                if isSelected {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 16))
                                        .foregroundStyle(.white, AppColors.accent)
                                        .padding(6)
                                }
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                Text(option.title)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary)
                                Text(option.subtitle)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 6)

            if activeTheme == .pureOLED {
                VStack(alignment: .leading, spacing: AppSpacing.sm) {
                    Text("OLED Accent Color")
                        .font(.subheadline.weight(.medium))

                    ScrollView(.horizontal) {
                        HStack(spacing: 12) {
                            ForEach(AppAccentTheme.allCases) { option in
                                let isSelected = accentRaw == option.rawValue
                                Button {
                                    withAnimation(.snappy) {
                                        accentRaw = option.rawValue
                                    }
                                } label: {
                                    VStack(spacing: 6) {
                                        ZStack {
                                            Circle()
                                                .fill(option.color)
                                                .frame(width: 34, height: 34)

                                            if isSelected {
                                                Image(systemName: "checkmark")
                                                    .font(.system(size: 13, weight: .bold))
                                                    .foregroundStyle(.black.opacity(0.8))
                                            }
                                        }
                                        .overlay {
                                            if isSelected {
                                                Circle()
                                                    .strokeBorder(.white, lineWidth: 2)
                                                    .frame(width: 40, height: 40)
                                            }
                                        }
                                        .frame(width: 42, height: 42)

                                        Text(option.title)
                                            .font(.caption2)
                                            .foregroundStyle(isSelected ? .primary : .secondary)
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .scrollIndicators(.hidden)
                }
                .padding(.vertical, 4)
            }
        }
    }

    private var processingSection: some View {
        Section {
            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                HStack {
                    Text("Default Image Quality")
                    Spacer()
                    Text("\(Int((imageQuality * 100).rounded()))%").foregroundStyle(AppColors.secondary)
                }
                Slider(value: $imageQuality, in: 0.1...1.0, step: 0.05)
                    .accessibilityLabel("Default image quality")
                    .accessibilityValue("\(Int((imageQuality * 100).rounded())) percent")
            }
            .padding(.vertical, AppSpacing.xs)

            Picker("Default PDF Compression", selection: $pdfCompression) {
                ForEach(CompressionQuality.allCases) { Text($0.rawValue).tag($0) }
            }
        } header: {
            Text("Processing")
        } footer: {
            Text("Starting values for the compressors. You can still change them each time.")
        }
    }

    private var privacySection: some View {
        Section {
            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                Text("Your files stay on your iPhone.").appHeadline()
                Text("Toolbox processes your documents, images and scans locally whenever possible. We don't upload your files to a server.")
                    .appSecondary()
            }
            .padding(.vertical, AppSpacing.xs)
            NavigationLink("Data & Privacy") { DataPrivacyView() }
            NavigationLink("Privacy Policy") { PrivacyPolicyView() }
        } header: {
            Text("Privacy")
        }
    }

    private var storageSection: some View {
        Section {
            LabeledContent("Generated Files", value: viewModel.totalSizeDescription(of: files))

            Button("Clear Recent History", role: .destructive) {
                viewModel.isConfirmingHistory = true
            }
            .disabled(recentItems.isEmpty)

            Button("Clear Generated Files", role: .destructive) {
                viewModel.isConfirmingFiles = true
            }
            .disabled(files.isEmpty)
        } header: {
            Text("Storage")
        }
    }

    private var aboutSection: some View {
        Section("About") {
            LabeledContent("Version", value: AppInfo.versionString)

            Button("Rate Toolbox") {
                if let url = AppLinks.reviewURL { openURL(url) } else { requestReview() }
            }

            Button("Contact Support") {
                if let url = AppLinks.supportURL { openURL(url) }
            }
        }
    }
}

#Preview {
    SettingsView()
        .modelContainer(for: [ProcessedFile.self, RecentItem.self], inMemory: true)
}
