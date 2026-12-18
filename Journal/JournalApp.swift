import SwiftUI
import SwiftData

@main
struct JournalApp: App {
    @State private var app = AppState()
    @State private var lock = AppLock()

    var body: some Scene {
        WindowGroup {
            Group {
                if lock.openedOnce { RootView() } else { Color.cloud.ignoresSafeArea() }
            }
            .environment(app)
            .preferredColorScheme(.light)
            .tint(Color.acc)
        }
        .modelContainer(for: [JournalEntry.self, QuickNote.self, CustomFeeling.self, CustomCategory.self])
    }
}

struct RootView: View {
    @Environment(AppState.self) private var app
    @Environment(\.modelContext) private var ctx
    @Query(sort: \CustomFeeling.created) private var customFeelings: [CustomFeeling]
    @Query(sort: \CustomCategory.created) private var customCategories: [CustomCategory]

    private var library: Library {
        Library(
            feelings: defaultFeelings + customFeelings.map { Feeling(key: $0.key, name: $0.name, hex: $0.hex, custom: true) },
            categories: defaultCategories + customCategories.map { JCategory(key: $0.key, name: $0.name, custom: true) }
        )
    }

    var body: some View {
        @Bindable var app = app
        NavigationStack(path: $app.path) {
            VStack(spacing: 0) {
                TopBar()
                content.frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .background(Color.cloud)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: JournalEntry.self) { EditorView(entry: $0) }
            .navigationDestination(for: CategoryRoute.self) { CategoryDetailView(key: $0.key) }
        }
        .environment(\.library, library)
        .task { ArtifactImporter.runIfNeeded(ctx) }
    }

    @ViewBuilder private var content: some View {
        switch app.tab {
        case .inicio: HomeView()
        case .rapido: QuickView()
        case .arquivo: ArchiveView()
        case .categorias: CategoriesView()
        case .memorias: MemoriesView()
        case .humor: MoodView()
        case .inspiracao: InspirationView()
        case .capsula: CapsuleView()
        case .busca: SearchView()
        }
    }
}

/// Menu no topo, ao lado do nome Journal
struct TopBar: View {
    @Environment(AppState.self) private var app
    var body: some View {
        HStack(spacing: 8) {
            Image("cat_face").resizable().scaledToFit().frame(width: 30)
            Text("Journal").font(.brand(24)).foregroundStyle(Theme.brand).fixedSize()
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 4) {
                        ForEach(JTab.allCases) { t in
                            Button { app.tab = t } label: {
                                Text(t.title)
                                    .font(.round(15, app.tab == t ? .bold : .semibold))
                                    .foregroundStyle(app.tab == t ? Color.navy : Color.muted)
                                    .padding(.horizontal, 13)
                                    .frame(height: 38)
                                    .background(app.tab == t ? AnyShapeStyle(Theme.mix) : AnyShapeStyle(Color.clear), in: Capsule())
                            }
                            .buttonStyle(.plain)
                            .id(t)
                        }
                    }
                    .padding(.trailing, 14)
                }
                .onChange(of: app.tab) { _, t in
                    withAnimation { proxy.scrollTo(t, anchor: .center) }
                }
            }
        }
        .padding(.leading, 14)
        .padding(.vertical, 6)
        .background(Color.cloud)
        .overlay(alignment: .bottom) { Rectangle().fill(Color.line).frame(height: 1) }
    }
}
