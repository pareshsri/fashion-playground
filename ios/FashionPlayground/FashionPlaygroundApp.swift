import SwiftUI

@main
struct FashionPlaygroundApp: App {
    @State private var state = AppState()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(state)
                .tint(.ink)
                .preferredColorScheme(.light)
        }
    }
}

struct RootView: View {
    @Environment(AppState.self) private var state
    @Namespace private var zoom

    var body: some View {
        @Bindable var state = state
        NavigationStack(path: $state.path) {
            HomeView(zoom: zoom)
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .game(let g):
                        destination(for: g)
                            .zoomTransition(id: g.rawValue, in: zoom)
                    case .saved:
                        SavedView()
                    }
                }
        }
        .onAppear { FX.soundOn = state.soundOn }
        .onChange(of: state.soundOn) { _, v in FX.soundOn = v }
    }

    @ViewBuilder
    private func destination(for g: Game) -> some View {
        switch g {
        case .spot: SpotView()
        case .then: ThenNowView()
        case .stories: StoriesView()
        }
    }
}
