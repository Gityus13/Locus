import SwiftUI

struct RootView: View {
    @Environment(AppState.self) private var app
    @Environment(LocationManager.self) private var locationManager
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            Palette.background.ignoresSafeArea()

            // The map stays alive underneath so its camera and selection survive tab changes.
            MainMapView()

            if app.tab != .map {
                screen
                    .background(Palette.background.ignoresSafeArea())
                    .transition(.opacity.combined(with: .offset(y: 14)))
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !app.isSearching {
                BottomNavigation()
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .overlay(alignment: .top) {
            if let toast = app.toast {
                ToastView(toast: toast)
                    .padding(.top, 8)
                    .padding(.horizontal, 16)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .id(toast.id)
            }
        }
        .animation(.smooth(duration: 0.3), value: app.tab)
        .sensoryFeedback(.selection, trigger: app.tab)
        .sensoryFeedback(trigger: app.toast) { (_: Toast?, new: Toast?) -> SensoryFeedback? in
            guard let new else { return nil }
            switch new.kind {
            case .error: return .error
            case .success: return .success
            case .info: return .impact(weight: .light)
            }
        }
        .task {
            if locationManager.authorization == .notDetermined {
                locationManager.requestAuthorization()
            }
            locationManager.start()
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active:
                locationManager.refresh()
                locationManager.start()
            case .background:
                locationManager.stop()
            default:
                break
            }
        }
    }

    @ViewBuilder
    private var screen: some View {
        switch app.tab {
        case .locations: LocationsView()
        case .develop: DevelopmentModeView()
        case .settings: SettingsView()
        case .map: EmptyView()
        }
    }
}
