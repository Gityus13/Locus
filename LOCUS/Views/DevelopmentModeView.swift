import SwiftUI
import UIKit

/// Tools for testing location-dependent apps with Apple's supported workflow.
/// Nothing here changes the GPS location that other apps receive.
struct DevelopmentModeView: View {
    @Environment(AppState.self) private var app
    @Environment(LocationManager.self) private var locationManager

    @State private var waypointName = ""
    @State private var gpxURL: URL?
    @State private var gpxError: String?

    private struct GPXInput: Equatable {
        var coordinate: Coordinate
        var name: String
    }

    private var working: WorkingLocation? {
        app.workingLocation(actual: locationManager.fix)
    }

    private var gpxInput: GPXInput? {
        guard let working else { return nil }
        let custom = waypointName.trimmed
        return GPXInput(coordinate: working.coordinate, name: custom.isEmpty ? working.name : custom)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    limitationBanner
                    coordinateCard
                    deviceCard
                    sessionCard
                    exportCard
                    instructionsCard
                }
                .padding(16)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Palette.background)
            .navigationTitle("Development")
            .navigationBarTitleDisplayMode(.large)
        }
        .task(id: gpxInput) { regenerateGPX() }
    }

    // MARK: Cards

    private var limitationBanner: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "info.circle.fill")
                .foregroundStyle(Palette.accent)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text("What this can and can't do")
                    .font(Typography.headline)
                    .foregroundStyle(Palette.textPrimary)
                Text("iOS doesn't let an app change the location other apps receive, so LOCUS can't do it from the phone. Apple does allow it from a computer over USB through its developer tools. LOCUS picks the point and gives you the exact command and GPX file to push it.")
                    .font(Typography.callout)
                    .foregroundStyle(Palette.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private var coordinateCard: some View {
        @Bindable var app = app
        return VStack(alignment: .leading, spacing: 12) {
            Text("Simulation coordinate").sectionLabel()
            Picker("Source", selection: $app.activeSource) {
                ForEach(LocationSource.allCases) { source in
                    Text(source.title).tag(source)
                }
            }
            .pickerStyle(.segmented)

            if let working {
                VStack(alignment: .leading, spacing: 4) {
                    Text(working.name)
                        .font(Typography.headline)
                        .foregroundStyle(Palette.textPrimary)
                    Text(working.coordinate.displayString)
                        .font(Typography.mono)
                        .foregroundStyle(Palette.textPrimary)
                }
            } else if app.activeSource == .selected {
                emptyHint("Nothing selected yet. Pick a place on the map first.", action: "Choose on map") {
                    withAnimation(.spring(duration: 0.4, bounce: 0.2)) { app.tab = .map }
                }
            } else {
                emptyHint(locationManager.status.detail, action: nil, perform: nil)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    @ViewBuilder
    private func emptyHint(_ text: String, action: String?, perform: (() -> Void)?) -> some View {
        Text(text)
            .font(Typography.callout)
            .foregroundStyle(Palette.textSecondary)
        if let action, let perform {
            Button(action, action: perform)
                .buttonStyle(LocusButtonStyle(kind: .secondary))
        }
    }

    private var deviceCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Show in all apps").sectionLabel()
            Text("To make Maps and other apps on this iPhone see the point, push it from a Mac over USB. The phone can't do this on its own.")
                .font(Typography.callout)
                .foregroundStyle(Palette.textSecondary)

            if let working {
                Text(working.coordinate.deviceLocationCommand)
                    .font(Typography.monoSmall)
                    .foregroundStyle(Palette.textPrimary)
                    .textSelection(.enabled)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Palette.elevated, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }

            Button {
                copy(working?.coordinate.deviceLocationCommand, message: "Mac command copied")
            } label: {
                Label("Copy Mac command", systemImage: "desktopcomputer")
            }
            .buttonStyle(LocusButtonStyle(kind: .primary))
            .disabled(working == nil)

            instruction(
                "Setup on the Mac (once)",
                """
                1. On the iPhone, turn on Settings > Privacy & Security > Developer Mode, connect it to the Mac with a cable, and tap Trust.
                2. In Terminal run: python3 -m pip install -U pymobiledevice3
                3. Mount the developer image: pymobiledevice3 mounter auto-mount
                """
            )
            instruction(
                "Each time",
                """
                1. Terminal 1: sudo pymobiledevice3 remote tunneld (leave it open).
                2. Terminal 2: paste the command above. It keeps running while the location is active.
                3. To go back to your real location press Ctrl+C, then run: pymobiledevice3 developer dvt simulate-location clear
                """
            )
            Text("Some apps notice or forbid fake locations, and your IP address and Wi-Fi can still give away where you are. The location also resets if you reboot the phone.")
                .font(Typography.caption)
                .foregroundStyle(Palette.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private var sessionCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Session").sectionLabel()

            if let started = app.simulationStartedAt {
                TimelineView(.periodic(from: started, by: 1)) { context in
                    HStack(spacing: 10) {
                        PulsingDot()
                        Text("Active for \(elapsed(from: started, to: context.date))")
                            .font(Typography.headline)
                            .foregroundStyle(Palette.textPrimary)
                    }
                }
                Text("This session only exists inside LOCUS. Other apps keep receiving your device's real GPS.")
                    .font(Typography.callout)
                    .foregroundStyle(Palette.textSecondary)
            } else {
                Text("No session running.")
                    .font(Typography.callout)
                    .foregroundStyle(Palette.textSecondary)
            }

            Button {
                withAnimation(.spring(duration: 0.4, bounce: 0.25)) {
                    if app.isSimulating {
                        app.stopSimulation()
                    } else {
                        app.startSimulation()
                    }
                }
            } label: {
                Label(
                    app.isSimulating ? "Stop session" : "Start session",
                    systemImage: app.isSimulating ? "stop.fill" : "play.fill"
                )
            }
            .buttonStyle(LocusButtonStyle(kind: app.isSimulating ? .destructive : .primary))
            .disabled(working == nil && !app.isSimulating)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private var exportCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Export").sectionLabel()

            TextField(
                "Waypoint name",
                text: $waypointName,
                prompt: Text(working?.name ?? "LOCUS Location")
            )
            .textFieldStyle(.plain)
            .padding(.horizontal, 12)
            .frame(minHeight: 44)
            .foregroundStyle(Palette.textPrimary)
            .background(Palette.elevated, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            if let gpxError {
                Label(gpxError, systemImage: "exclamationmark.triangle.fill")
                    .font(Typography.callout)
                    .foregroundStyle(Palette.danger)
            }

            if let gpxURL {
                ShareLink(item: gpxURL) {
                    Label("Share GPX file", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(LocusButtonStyle(kind: .primary))
            } else {
                Button {} label: {
                    Label("Share GPX file", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(LocusButtonStyle(kind: .primary))
                .disabled(true)
            }

            HStack(spacing: 10) {
                Button { copy(working?.coordinate.decimalString, message: "Coordinates copied") } label: {
                    Label("Copy coordinates", systemImage: "doc.on.doc")
                }
                .buttonStyle(LocusButtonStyle(kind: .secondary))
                .disabled(working == nil)

                Button { copy(working?.coordinate.simctlCommand, message: "simctl command copied") } label: {
                    Label("Copy simctl", systemImage: "terminal")
                }
                .buttonStyle(LocusButtonStyle(kind: .secondary))
                .disabled(working == nil)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private var instructionsCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Xcode workflow").sectionLabel()
                .padding(.bottom, 8)

            instruction(
                "Test in the iOS Simulator",
                """
                Run your app in the Simulator, then choose Features > Location > Custom Location and enter the coordinates above. Or copy the simctl command and run it in Terminal while the Simulator is booted.
                """
            )
            instruction(
                "Test on a connected iPhone",
                """
                Run your own app from Xcode. While it runs, click the location arrow in the debug bar at the bottom of Xcode and pick a GPX file. Simulation applies for that debug session, and you can end it from the same menu.
                """
            )
            instruction(
                "Import the GPX file into a project",
                """
                Share the GPX file to your Mac with AirDrop or Files. In Xcode choose File > Add Files to your project and tick "Copy items if needed". The file then shows up in the debug bar's location menu. To start every run there, open Product > Scheme > Edit Scheme > Run > Options and set Default Location.
                """
            )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private func instruction(_ title: String, _ body: String) -> some View {
        DisclosureGroup {
            Text(body)
                .font(Typography.callout)
                .foregroundStyle(Palette.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 6)
        } label: {
            Text(title)
                .font(Typography.body)
                .foregroundStyle(Palette.textPrimary)
        }
        .tint(Palette.accent)
        .padding(.vertical, 6)
    }

    // MARK: Helpers

    private func regenerateGPX() {
        guard let input = gpxInput else {
            gpxURL = nil
            gpxError = nil
            return
        }
        do {
            gpxURL = try GPXExportService.writeFile(name: input.name, coordinate: input.coordinate)
            gpxError = nil
        } catch {
            gpxURL = nil
            gpxError = error.localizedDescription
        }
    }

    private func copy(_ string: String?, message: String) {
        guard let string else { return }
        UIPasteboard.general.string = string
        app.showToast(message, kind: .success)
    }

    private func elapsed(from start: Date, to now: Date) -> String {
        let seconds = max(0, Int(now.timeIntervalSince(start)))
        return String(format: "%02ld:%02ld", seconds / 60, seconds % 60)
    }
}
