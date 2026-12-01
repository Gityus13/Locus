import SwiftUI
import MapKit
import SwiftData

enum MapStyleChoice: String, CaseIterable, Identifiable {
    case standard, hybrid, satellite

    var id: String { rawValue }

    var title: String {
        switch self {
        case .standard: "Standard"
        case .hybrid: "Hybrid"
        case .satellite: "Satellite"
        }
    }

    var icon: String {
        switch self {
        case .standard: "map"
        case .hybrid: "square.2.layers.3d"
        case .satellite: "globe.americas"
        }
    }

    var style: MapStyle {
        switch self {
        case .standard: .standard(elevation: .realistic)
        case .hybrid: .hybrid(elevation: .realistic)
        case .satellite: .imagery(elevation: .realistic)
        }
    }
}

struct MainMapView: View {
    @Environment(AppState.self) private var app
    @Environment(LocationManager.self) private var locationManager
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Query(sort: \SavedLocation.createdAt, order: .reverse) private var saved: [SavedLocation]

    @State private var camera: MapCameraPosition = .userLocation(fallback: .automatic)
    @State private var currentCamera: MapCamera?
    @State private var styleChoice: MapStyleChoice = .standard
    @State private var showLocationAlert = false
    @Namespace private var mapScope
    @Namespace private var searchNamespace

    private var isCompact: Bool { verticalSizeClass == .compact }

    var body: some View {
        ZStack {
            mapLayer
            topOverlay
            controlsOverlay
            panelOverlay
            if app.isSearching {
                SearchView(namespace: searchNamespace)
                    .transition(.opacity)
            }
        }
        .mapScope(mapScope)
        .onChange(of: app.focusRequest) { _, request in
            if let request { fly(to: request) }
        }
        .alert("Actual location unavailable", isPresented: $showLocationAlert) {
            if locationManager.status.needsSettings {
                Button("Open Settings") { SystemSettings.open() }
            }
            Button("OK", role: .cancel) {}
        } message: {
            Text(locationManager.status.detail)
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: app.selection?.id)
        .sensoryFeedback(.selection, trigger: styleChoice)
    }

    // MARK: Map

    private var visibleSaved: [SavedLocation] {
        let selected = app.selection?.coordinate
        return saved.filter { item in
            guard let selected else { return true }
            return !item.coordinate.isNear(selected)
        }
    }

    private var mapLayer: some View {
        MapReader { proxy in
            Map(position: $camera, interactionModes: .all, scope: mapScope) {
                UserAnnotation()

                ForEach(visibleSaved) { item in
                    Annotation(item.name, coordinate: item.coordinate.cl, anchor: .center) {
                        Button {
                            open(item)
                        } label: {
                            SavedDot()
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Saved location \(item.name)")
                    }
                }

                if let place = app.selection {
                    Annotation("Selected location", coordinate: place.coordinate.cl, anchor: .bottom) {
                        LocationMarker()
                            .id(place.id)
                    }
                }
            }
            .annotationTitles(.hidden)
            .mapStyle(styleChoice.style)
            .mapControlVisibility(.hidden)
            .onMapCameraChange(frequency: .onEnd) { context in
                currentCamera = context.camera
                app.visibleRegion = context.region
            }
            .onTapGesture { point in
                guard let tapped = proxy.convert(point, from: .local) else { return }
                withAnimation(.spring(duration: 0.45, bounce: 0.3)) {
                    app.select(Coordinate(tapped))
                }
            }
        }
        .ignoresSafeArea()
    }

    // MARK: Overlays

    private var topOverlay: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !app.isSearching {
                SearchPill(namespace: searchNamespace) {
                    withAnimation(.spring(duration: 0.45, bounce: 0.15)) { app.isSearching = true }
                }
                .frame(maxWidth: isCompact ? 420 : CGFloat.infinity)

                HStack(spacing: 8) { chips }
            }
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var chips: some View {
        if locationManager.status.isProblem {
            StatusChip(icon: "location.slash", text: "Actual location unavailable", tint: Palette.danger) {
                showLocationAlert = true
            }
        }
        if app.isSimulating {
            StatusChip(icon: "hammer.fill", text: "Dev session, in LOCUS only", tint: Palette.accent) {
                withAnimation(.spring(duration: 0.4, bounce: 0.2)) { app.tab = .develop }
            }
        }
    }

    private var controlsOverlay: some View {
        VStack(spacing: 10) {
            MapCompass(scope: mapScope)

            VStack(spacing: 0) {
                Menu {
                    Picker("Map style", selection: $styleChoice) {
                        ForEach(MapStyleChoice.allCases) { choice in
                            Label(choice.title, systemImage: choice.icon).tag(choice)
                        }
                    }
                } label: {
                    MapControlIcon(systemName: styleChoice.icon)
                }
                .accessibilityLabel("Map style")
                .accessibilityValue(styleChoice.title)

                controlDivider

                Button { zoom(by: 0.5) } label: { MapControlIcon(systemName: "plus") }
                    .buttonStyle(PressableStyle())
                    .accessibilityLabel("Zoom in")

                controlDivider

                Button { zoom(by: 2) } label: { MapControlIcon(systemName: "minus") }
                    .buttonStyle(PressableStyle())
                    .accessibilityLabel("Zoom out")

                controlDivider

                Button(action: goToActual) {
                    MapControlIcon(systemName: locationIcon, tint: locationTint)
                }
                .buttonStyle(PressableStyle())
                .accessibilityLabel("Go to my actual location")
            }
            .frame(width: 44)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Palette.hairline, lineWidth: 1)
            )
        }
        .padding(.trailing, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
    }

    private var controlDivider: some View {
        Rectangle().fill(Palette.hairline).frame(height: 1).padding(.horizontal, 8)
    }

    private var locationIcon: String {
        let status = locationManager.status
        if status.isAvailable { return "location.fill" }
        if status.isProblem { return "location.slash" }
        return "location"
    }

    private var locationTint: Color {
        locationManager.status.isAvailable ? Palette.accent : Palette.textPrimary
    }

    private var panelOverlay: some View {
        VStack {
            Spacer()
            if let place = app.selection {
                LocationPanel(place: place, existing: saved.first { $0.coordinate.isNear(place.coordinate) })
                    .frame(maxWidth: isCompact ? 380 : 560)
                    .frame(maxWidth: .infinity, alignment: isCompact ? .leading : .center)
                    .padding(.horizontal, 12)
                    .padding(.bottom, 8)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
    }

    // MARK: Actions

    private func fly(to request: FocusRequest) {
        withAnimation(.smooth(duration: 1.1)) {
            camera = .camera(
                MapCamera(centerCoordinate: request.coordinate.cl, distance: request.distance, heading: 0, pitch: 0)
            )
        }
    }

    private func zoom(by factor: Double) {
        guard let current = currentCamera else { return }
        let distance = min(max(current.distance * factor, 150), 40_000_000)
        let next = MapCamera(
            centerCoordinate: current.centerCoordinate,
            distance: distance,
            heading: current.heading,
            pitch: current.pitch
        )
        currentCamera = next
        withAnimation(.smooth(duration: 0.35)) { camera = .camera(next) }
    }

    private func goToActual() {
        switch locationManager.status {
        case .available(let fix):
            app.focusRequest = FocusRequest(coordinate: fix.coordinate, distance: 1500)
        case .notDetermined:
            locationManager.requestAuthorization()
        case .searching:
            app.showToast("Still waiting for a GPS fix.", kind: .info)
        case .servicesDisabled, .restricted, .denied, .failed:
            showLocationAlert = true
        }
    }

    private func open(_ item: SavedLocation) {
        withAnimation(.spring(duration: 0.45, bounce: 0.25)) {
            app.select(item.coordinate, title: item.name, address: item.address, focus: true, focusDistance: 2000)
        }
    }
}
