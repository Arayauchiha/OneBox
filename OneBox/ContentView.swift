import SwiftUI

enum MainTab: Hashable {
    case home
    case tools
    case files
    case create
}

struct ContentView: View {
    @State private var selectedTab: MainTab = .home
    @State private var previousTab: MainTab = .home
    @State private var menuProgress: CGFloat = 0
    @State private var quickActionTool: OperationItem?

    @EnvironmentObject private var sessionState: SessionState

    private let menuAnimation = Animation.bouncy(duration: 0.42, extraBounce: 0.08)
    private let operations: [QuickOperation] = [
        .init(icon: "doc.richtext", title: "Image to PDF", subtitle: "Convert photos to PDF"),
        .init(icon: "arrow.down.doc", title: "Compress PDF", subtitle: "Reduce file size"),
        .init(icon: "doc.on.doc", title: "Merge PDF", subtitle: "Combine multiple PDFs"),
        .init(icon: "text.viewfinder", title: "OCR", subtitle: "Extract text quickly"),
        .init(icon: "folder", title: "Open Files", subtitle: "View saved outputs"),
        .init(icon: "wrench.and.screwdriver", title: "Open Tools", subtitle: "Browse all utilities")
    ]

    @Environment(\.verticalSizeClass) private var verticalSizeClass

    var body: some View {
        ZStack {
            TabView(selection: $selectedTab) {
                Tab("Home", systemImage: "house", value: MainTab.home) {
                    HomeScreen()
                }

                Tab("Tools", systemImage: "wrench.and.screwdriver", value: MainTab.tools) {
                    ToolsScreen()
                }

                Tab("Files", systemImage: "folder", value: MainTab.files) {
                    FilesScreen()
                }

                if #available(iOS 27.0, *) {
                    Tab("Add", systemImage: "plus", value: MainTab.create, role: .prominent) {
                        Color.clear
                            .accessibilityHidden(true)
                    }
                } else {
                    Tab("Add", systemImage: "plus", value: MainTab.create, role: .search) {
                        Color.clear
                            .accessibilityHidden(true)
                    }
                }
            }

            Color.black
                .opacity(0.16 * menuProgress)
                .ignoresSafeArea()
                .allowsHitTesting(menuProgress > 0.01)
                .onTapGesture {
                    closeMenu()
                }

            FloatingActionCluster(operations: operations, progress: menuProgress) { operation in
                handleQuickOperation(operation)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
            .padding(.trailing, 20)
            .padding(.bottom, verticalSizeClass == .compact ? 28 : 120)
            .allowsHitTesting(menuProgress > 0.01)
            .zIndex(100)
            .ignoresSafeArea(edges: .bottom)

            // (No overlay Add button — Add tab is now a separate search-role tab)
        }
        .onChange(of: selectedTab) { _, newValue in
            if newValue == .create {
                // keep the visible tab unchanged and toggle the floating cluster
                selectedTab = previousTab
                withAnimation(menuAnimation) {
                    menuProgress = menuProgress > 0.5 ? 0 : 1
                }
                return
            }
            previousTab = newValue
        }
        .onDisappear {
            menuProgress = 0
        }
        .sheet(item: $quickActionTool) { tool in
            NavigationStack {
                ToolDestinationScreen(tool: tool, initialItems: sessionState.selectedItems)
            }
        }
    }

    private func closeMenu() {
        withAnimation(menuAnimation) {
            menuProgress = 0
        }
    }

    private func handleQuickOperation(_ operation: QuickOperation) {
        closeMenu()

        switch operation.title {
        case "Open Files":
            selectedTab = .files
        case "Open Tools":
            selectedTab = .tools
        default:
            if let tool = toolCategories
                .flatMap(\.tools)
                .first(where: { $0.title == operation.title }) {
                quickActionTool = tool
                selectedTab = .tools
            }
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(SessionState())
}
