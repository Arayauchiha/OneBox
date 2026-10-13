import PhotosUI
import QuickLookThumbnailing
import SwiftUI
import UniformTypeIdentifiers
import VisionKit

struct HomeScreen: View {
    @Environment(\.scenePhase) private var scenePhase
    @EnvironmentObject private var sessionState: SessionState

    @State private var showFileImporter = false
    @State private var showPhotosPicker = false
    @State private var showCameraPicker = false
    @State private var showDocumentScanner = false
    @State private var selectedPhotoItems: [PhotosPickerItem] = []
    @State private var importStatusText = "No recent import"
    @State private var showWorkspace = false
    @State private var storedFiles: [StoredAppFile] = []
    @State private var filePendingRename: StoredAppFile?
    @State private var renameText = ""
    @State private var showingRenameAlert = false
    @State private var showImportOptions = false

    private var recentFiles: [StoredAppFile] {
        Array(storedFiles.prefix(6))
    }

    @ViewBuilder
    private func recentFileRow(_ file: StoredAppFile) -> some View {
        HStack(spacing: 12) {
            Image(systemName: file.iconName)
                .font(.body.weight(.medium))
                .frame(width: 32, height: 32)
                .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 6, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                Text(file.fileName)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)

                HStack(spacing: 8) {
                    Text(file.typeLabel)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)

                    if file.kind == .pdf, let pageCount = file.pageCount {
                        Text("\(pageCount) pages")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Text(file.sizeLabel)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()
        }
        .padding(12)
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 16) {
                    heroContent
                        .padding(.top, 8)

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Recent Outputs")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .padding(.leading, 4)

                        if recentFiles.isEmpty {
                            Text("No outputs yet. Generate something from a tool and it will appear here.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .center)
                                .padding(.vertical, 40)
                                .oneBoxGlassCard()
                        } else {
                            ForEach(recentFiles) { file in
                                NavigationLink(value: file) {
                                    recentFileRow(file)
                                        .oneBoxGlassCard()
                                }
                                .buttonStyle(.plain)
                                .contextMenu {
                                    Button {
                                        beginRename(file)
                                    } label: {
                                        Label("Rename", systemImage: "pencil")
                                    }

                                    ShareLink(item: file.fileURL) {
                                        Label("Share", systemImage: "square.and.arrow.up")
                                    }

                                    Button(role: .destructive) {
                                        deleteFile(file)
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 120)
            }
            .navigationTitle("Home")
            .navigationDestination(isPresented: $showWorkspace, destination: workspaceDestination)
            .navigationDestination(for: StoredAppFile.self) { file in
                HomeRecentFileDetailScreen(file: file)
            }
            .fileImporter(
                isPresented: $showFileImporter,
                allowedContentTypes: [.item],
                allowsMultipleSelection: true
            ) { result in
                handleFileImport(result)
            }
            .photosPicker(
                isPresented: $showPhotosPicker,
                selection: $selectedPhotoItems,
                maxSelectionCount: nil,
                matching: .images
            )
            .sheet(isPresented: $showCameraPicker) {
                CameraPickerView(isPresented: $showCameraPicker) { image in
                    if let image {
                        let importItem = ImportSelectionItem.fromCamera(image: image)
                        sessionState.selectedItems = [importItem]
                        sessionState.activeSelectionID = importItem.id
                        sessionState.activeDocument = ImportedDocument.fromSelections([importItem])
                        importStatusText = "Captured 1 photo"
                    } else {
                        importStatusText = "Camera cancelled"
                    }
                }
                .ignoresSafeArea()
            }
            .sheet(isPresented: $showDocumentScanner) {
                DocumentScannerView(
                    onCancel: { importStatusText = "Scan cancelled" },
                    onFail: { _ in importStatusText = "Document scanner failed" },
                    onComplete: { images in
                        guard !images.isEmpty else { return }
                        let importItems = images.enumerated().map { index, image in
                            ImportSelectionItem.fromCamera(image: image)
                        }
                        sessionState.selectedItems = importItems
                        sessionState.activeSelectionID = importItems.first?.id
                        sessionState.activeDocument = ImportedDocument.fromSelections(importItems)
                        importStatusText = "Scanned \(images.count) page\(images.count == 1 ? "" : "s")"
                    }
                )
            }
            .onChange(of: selectedPhotoItems) { _, newItems in
                handlePhotoSelections(newItems)
            }
            .onAppear {
                reloadRecentFiles()
            }
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .active {
                    reloadRecentFiles()
                }
            }
            .alert("Rename File", isPresented: $showingRenameAlert) {
                TextField("New file name", text: $renameText)
                Button("Cancel", role: .cancel) {
                    filePendingRename = nil
                    renameText = ""
                }
                Button("Save") {
                    commitRename()
                }
            } message: {
                Text("Enter a new file name. Extension is kept automatically.")
            }
            .confirmationDialog("Import Document", isPresented: $showImportOptions, titleVisibility: .visible) {
                Button {
                    if VNDocumentCameraViewController.isSupported {
                        showDocumentScanner = true
                    } else {
                        importStatusText = "Document scanner not supported on this device"
                    }
                } label: {
                    Label("Scan Document", systemImage: "doc.viewfinder")
                }

                Button {
                    showPhotosPicker = true
                } label: {
                    Label("Photo Library", systemImage: "photo.on.rectangle")
                }

                Button {
                    if UIImagePickerController.isSourceTypeAvailable(.camera) {
                        showCameraPicker = true
                    } else {
                        importStatusText = "Camera not available"
                    }
                } label: {
                    Label("Take Photo or Video", systemImage: "camera")
                }

                Button {
                    showFileImporter = true
                } label: {
                    Label("Choose File", systemImage: "folder")
                }
            }
        }
    }

    @ViewBuilder
    private var heroContent: some View {
        if let document = sessionState.activeDocument {
            ImportedHeroCard(
                document: document,
                previewDocument: heroPreviewDocument,
                selectedItems: sessionState.selectedItems,
                activeSelectedItemID: sessionState.activeSelectionID,
                onReplaceFromPhotos: {
                    showPhotosPicker = true
                },
                onReplaceFromCamera: {
                    if UIImagePickerController.isSourceTypeAvailable(.camera) {
                        showCameraPicker = true
                    } else {
                        importStatusText = "Camera not available"
                    }
                },
                onReplaceFromFiles: {
                    showFileImporter = true
                },
                onCancel: {
                    withAnimation(.easeInOut(duration: 0.22)) {
                        sessionState.selectedItems = []
                        sessionState.activeSelectionID = nil
                        sessionState.activeDocument = nil
                        importStatusText = "No recent import"
                    }
                },
                onContinue: {
                    showWorkspace = true
                },
                showActionButtons: true,
                onRemoveSelectedItem: { id in
                    sessionState.selectedItems.removeAll { $0.id == id }
                    if sessionState.activeSelectionID == id {
                        sessionState.activeSelectionID = sessionState.selectedItems.first?.id
                    }
                    sessionState.activeDocument = ImportedDocument.fromSelections(sessionState.selectedItems)
                    if sessionState.selectedItems.isEmpty {
                        importStatusText = "No recent import"
                    }
                },
                onSelectSelectedItem: { id in
                    sessionState.activeSelectionID = id
                }
            )
            .transition(.opacity.combined(with: .scale(scale: 0.98)))
        } else {
            importMenuCard
                .transition(.opacity.combined(with: .scale(scale: 0.98)))
        }
    }

    private var importMenuCard: some View {
        Button {
            showImportOptions = true
        } label: {
            ImportHeroLabel(statusText: importStatusText)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func workspaceDestination() -> some View {
        if let document = sessionState.activeDocument {
            DocumentWorkspaceScreen(
                document: document,
                previewDocument: heroPreviewDocument,
                selectedItems: sessionState.selectedItems,
                activeSelectedItemID: sessionState.activeSelectionID,
                onReplaceFromPhotos: {
                    showWorkspace = false
                    DispatchQueue.main.async {
                        showPhotosPicker = true
                    }
                },
                onReplaceFromCamera: {
                    showWorkspace = false
                    DispatchQueue.main.async {
                        if UIImagePickerController.isSourceTypeAvailable(.camera) {
                            showCameraPicker = true
                        } else {
                            importStatusText = "Camera not available"
                        }
                    }
                },
                onReplaceFromFiles: {
                    showWorkspace = false
                    DispatchQueue.main.async {
                        showFileImporter = true
                    }
                },
                onCancelDocument: {
                    showWorkspace = false
                    sessionState.selectedItems = []
                    sessionState.activeSelectionID = nil
                    sessionState.activeDocument = nil
                    importStatusText = "No recent import"
                },
                onRemoveSelectedItem: { id in
                    sessionState.selectedItems.removeAll { $0.id == id }
                    if sessionState.activeSelectionID == id {
                        sessionState.activeSelectionID = sessionState.selectedItems.first?.id
                    }
                    sessionState.activeDocument = ImportedDocument.fromSelections(sessionState.selectedItems)
                    if sessionState.selectedItems.isEmpty {
                        showWorkspace = false
                        importStatusText = "No recent import"
                    }
                },
                onSelectSelectedItem: { id in
                    sessionState.activeSelectionID = id
                }
            )
        } else {
            EmptyView()
        }
    }

    private func handleFileImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            let importItems = urls.map(ImportSelectionItem.fromFile)
            sessionState.selectedItems = importItems
            sessionState.activeSelectionID = importItems.first?.id
            sessionState.activeDocument = ImportedDocument.fromSelections(importItems)
            importStatusText = "Imported \(urls.count) file\(urls.count == 1 ? "" : "s")"
        case .failure:
            importStatusText = "Import failed"
        }
    }

    private func handlePhotoSelections(_ items: [PhotosPickerItem]) {
        guard !items.isEmpty else { return }
        Task {
            var loadedImages: [(image: UIImage, bytes: Int)] = []

            for item in items {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    loadedImages.append((image, data.count))
                }
            }

            await MainActor.run {
                if !loadedImages.isEmpty {
                    let importItems = loadedImages.enumerated().map { index, element in
                        ImportSelectionItem.fromPhoto(image: element.image, byteCount: element.bytes, index: index)
                    }
                    sessionState.selectedItems = importItems
                    sessionState.activeSelectionID = importItems.first?.id
                    sessionState.activeDocument = ImportedDocument.fromSelections(importItems)
                    importStatusText = "Imported \(loadedImages.count) photo\(loadedImages.count == 1 ? "" : "s")"
                } else {
                    importStatusText = "Photo import failed"
                }
                selectedPhotoItems = []
            }
        }
    }

    private var heroPreviewDocument: ImportedDocument? {
        guard let document = sessionState.activeDocument else { return nil }
        guard let activeSelectionID = sessionState.activeSelectionID,
              let selectedItem = sessionState.selectedItems.first(where: { $0.id == activeSelectionID }) else {
            return document
        }

        return document.withPreview(
            previewImage: selectedItem.previewImage,
            previewURL: selectedItem.fileURL,
            previewKey: activeSelectionID.uuidString
        )
    }

    private func reloadRecentFiles() {
        storedFiles = OneBoxFileStore.loadAll()
    }

    private func beginRename(_ file: StoredAppFile) {
        filePendingRename = file
        renameText = (file.fileName as NSString).deletingPathExtension
        showingRenameAlert = true
    }

    private func commitRename() {
        guard let file = filePendingRename else { return }
        let newName = renameText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !newName.isEmpty else { return }

        do {
            _ = try OneBoxFileStore.rename(fileID: file.id, newName: newName)
            reloadRecentFiles()
        } catch {
            // Keep the UI calm for now; we can add explicit error toast later.
        }

        filePendingRename = nil
        renameText = ""
    }

    private func deleteFile(_ file: StoredAppFile) {
        do {
            try OneBoxFileStore.delete(fileID: file.id)
            reloadRecentFiles()
        } catch {
            // Keep the UI calm for now; we can add explicit error toast later.
        }
    }
}

private struct HomeRecentFileDetailScreen: View {
    let file: StoredAppFile

    var body: some View {
        QuickLookDocumentPreview(url: file.fileURL)
            .ignoresSafeArea(edges: .bottom)
            .navigationTitle(file.fileName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    ShareLink(item: file.fileURL) {
                        Image(systemName: "square.and.arrow.up")
                    }
                }
            }
    }
}

private struct HomeFileThumbnailView: View {
    let file: StoredAppFile

    @Environment(\.displayScale) private var displayScale
    @State private var thumbnail: UIImage?

    var body: some View {
        Group {
            if let thumbnail {
                Image(uiImage: thumbnail)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: file.iconName)
                    .font(.body.weight(.medium))
                    .foregroundStyle(.secondary)
                    .background(Color(.tertiarySystemGroupedBackground))
            }
        }
        .frame(width: 42, height: 42)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(Color(.separator).opacity(0.25), lineWidth: 0.5)
        )
        .task(id: file.id) {
            loadThumbnail()
        }
    }

    private func loadThumbnail() {
        let request = QLThumbnailGenerator.Request(
            fileAt: file.fileURL,
            size: CGSize(width: 84, height: 84),
            scale: max(displayScale, 1),
            representationTypes: .thumbnail
        )

        QLThumbnailGenerator.shared.generateBestRepresentation(for: request) { representation, _ in
            guard let representation else { return }
            DispatchQueue.main.async {
                thumbnail = representation.uiImage
            }
        }
    }
}