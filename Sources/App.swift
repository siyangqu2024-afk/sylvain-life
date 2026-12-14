import SwiftUI

enum Theme {
    static let tint = Color(red: 0.18, green: 0.48, blue: 0.39)
    static let hero = Color(red: 0.18, green: 0.43, blue: 0.36)
    static func color(_ a: Area) -> Color {
        switch a {
        case .health: return Color(red: 0.20, green: 0.64, blue: 0.48)
        case .wealth: return Color(red: 0.23, green: 0.48, blue: 0.84)
        case .family: return Color(red: 0.88, green: 0.51, blue: 0.23)
        case .stop: return Color(red: 0.90, green: 0.22, blue: 0.17)
        }
    }
}

@main
struct SylvainLifeApp: App {
    @StateObject private var store = LifeStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .tint(Theme.tint)
        }
        #if os(macOS)
        .defaultSize(width: 1000, height: 740)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("随手记") { store.showCapture = true }
                    .keyboardShortcut("n")
            }
        }
        #endif
    }
}

struct RootView: View {
    @EnvironmentObject var store: LifeStore
    @Environment(\.scenePhase) private var phase

    var body: some View {
        Group {
            if !store.loaded {
                ProgressView()
            } else if store.folder == nil || !store.fileExists {
                SetupView()
            } else {
                MainView()
            }
        }
        .sheet(isPresented: $store.showCapture) {
            CaptureView().environmentObject(store)
        }
        .overlay(alignment: .top) {
            if let t = store.toast {
                Text(t)
                    .font(.subheadline.weight(.medium))
                    .padding(.horizontal, 18).padding(.vertical, 10)
                    .background(.regularMaterial, in: Capsule())
                    .shadow(color: .black.opacity(0.15), radius: 12, y: 4)
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.spring(duration: 0.3), value: store.toast)
        .onChange(of: phase) { _, p in
            if p == .active { store.reload() } else { store.flush() }
        }
    }
}

enum Tab: String, CaseIterable, Identifiable, Hashable {
    case today, review, text
    var id: String { rawValue }
    var title: String {
        switch self {
        case .today: return "今天"
        case .review: return "周回顾"
        case .text: return "文本与交接"
        }
    }
    var icon: String {
        switch self {
        case .today: return "sun.max"
        case .review: return "calendar"
        case .text: return "doc.text"
        }
    }
}

struct MainView: View {
    @EnvironmentObject var store: LifeStore
    @State private var tab: Tab? = .today

    var body: some View {
        #if os(iOS)
        TabView(selection: Binding(get: { tab ?? .today }, set: { tab = $0 })) {
            ForEach(Tab.allCases) { t in
                NavigationStack { page(t) }
                    .tabItem { Label(t == .text ? "文本" : t.title, systemImage: t.icon) }
                    .tag(t)
            }
        }
        #else
        NavigationSplitView {
            List(Tab.allCases, selection: $tab) { t in
                Label(t.title, systemImage: t.icon).tag(t)
            }
            .navigationSplitViewColumnWidth(min: 180, ideal: 210)
            .safeAreaInset(edge: .bottom) {
                VStack(alignment: .leading, spacing: 8) {
                    Button { store.showCapture = true } label: {
                        Label("随手记", systemImage: "plus").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    Text(store.status).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
                .padding(12)
            }
        } detail: {
            NavigationStack { page(tab ?? .today) }
        }
        #endif
    }

    @ViewBuilder func page(_ t: Tab) -> some View {
        switch t {
        case .today: TodayView()
        case .review: ReviewView()
        case .text: TextTabView()
        }
    }
}

extension View {
    @ViewBuilder func groupedList() -> some View {
        #if os(iOS)
        self.listStyle(.insetGrouped)
        #else
        self.listStyle(.inset(alternatesRowBackgrounds: false))
        #endif
    }

    @ViewBuilder func inlineTitle() -> some View {
        #if os(iOS)
        self.navigationBarTitleDisplayMode(.inline)
        #else
        self
        #endif
    }
}
