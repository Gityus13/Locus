import SwiftUI

/// Shows ACTUAL (from GPS) and SELECTED (picked in LOCUS) side by side, never merged.
struct LocationStatusCard: View {
    @Environment(AppState.self) private var app
    @Environment(LocationManager.self) private var locationManager

    var body: some View {
        @Bindable var app = app
        VStack(alignment: .leading, spacing: 16) {
            actualBlock
            Divider().overlay(Palette.hairline)
            selectedBlock
            Divider().overlay(Palette.hairline)
            VStack(alignment: .leading, spacing: 8) {
                Text("Working location").sectionLabel()
                Picker("Working location", selection: $app.activeSource) {
                    ForEach(LocationSource.allCases) { source in
                        Text(source.title).tag(source)
                    }
                }
                .pickerStyle(.segmented)
                Text(app.activeSource.explanation)
                    .font(Typography.caption)
                    .foregroundStyle(Palette.textSecondary)
            }
        }
        .cardStyle()
    }

    private var statusColor: Color {
        let status = locationManager.status
        if status.isAvailable { return Palette.success }
        if status.isProblem { return Palette.danger }
        return Palette.accent
    }

    private var actualBlock: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Circle().fill(statusColor).frame(width: 8, height: 8)
                Text("Actual location").sectionLabel()
            }
            switch locationManager.status {
            case .available(let fix):
                Text(fix.coordinate.displayString)
                    .font(Typography.mono)
                    .foregroundStyle(Palette.textPrimary)
                Text("Accuracy \(fix.accuracyDescription), \(fix.quality.lowercased())")
                    .font(Typography.caption)
                    .foregroundStyle(Palette.textSecondary)
                if locationManager.isReducedAccuracy {
                    Text("Approximate Location is on for LOCUS, so this position is intentionally imprecise.")
                        .font(Typography.caption)
                        .foregroundStyle(Palette.warning)
                }
            case .searching:
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text(locationManager.status.detail)
                        .font(Typography.callout)
                        .foregroundStyle(Palette.textSecondary)
                }
            default:
                Text(locationManager.status.headline)
                    .font(Typography.headline)
                    .foregroundStyle(Palette.textPrimary)
                Text(locationManager.status.detail)
                    .font(Typography.callout)
                    .foregroundStyle(Palette.textSecondary)
                if locationManager.status == .notDetermined {
                    Button("Allow location access") { locationManager.requestAuthorization() }
                        .buttonStyle(LocusButtonStyle(kind: .primary))
                } else if locationManager.status.needsSettings {
                    Button("Open Settings") { SystemSettings.open() }
                        .buttonStyle(LocusButtonStyle(kind: .secondary))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
    }

    private var selectedBlock: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Circle().fill(app.selection == nil ? Palette.textSecondary : Palette.accent)
                    .frame(width: 8, height: 8)
                Text("Selected location").sectionLabel()
            }
            if let selection = app.selection {
                Text(selection.title ?? "Dropped pin")
                    .font(Typography.headline)
                    .foregroundStyle(Palette.textPrimary)
                Text(selection.coordinate.displayString)
                    .font(Typography.mono)
                    .foregroundStyle(Palette.textPrimary)
            } else {
                Text("Nothing selected. Tap the map or search for a place.")
                    .font(Typography.callout)
                    .foregroundStyle(Palette.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
    }
}
