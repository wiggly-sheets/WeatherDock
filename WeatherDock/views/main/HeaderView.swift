import SwiftUI

struct HeaderView: View {
    @AppStorage("accent") private var accent = DefaultSettings.accent

    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 1) {
                Text(Date.now.formatted(.dateTime.weekday(.wide).day().month()))
                    .font(.headline)
                if let updated = WeatherData.shared.lastUpdated {
                    Text("Updated \(updated.formatted(date: .omitted, time: .shortened))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            if WeatherData.shared.isLoading {
                ProgressView().controlSize(.small)
            }
            Button {
                WeatherData.shared.refreshCurrentWeatherData()
            } label: {
                Image(systemName: "arrow.clockwise")
            }
            .buttonStyle(.glass)
            .help("Refresh (⌘R)")
            .accessibilityLabel("Refresh")
            Button {
                openSettings()
            } label: {
                Image(systemName: "gearshape")
            }
            .buttonStyle(.glass)
            .help("Settings (⌘,)")
            .accessibilityLabel("Settings")
            Menu {
                Button("Refresh", systemImage: "arrow.clockwise") { WeatherData.shared.refreshCurrentWeatherData() }
                Button("Settings…", systemImage: "gearshape") { openSettings() }
                Divider()
                Button("Quit WeatherDock", systemImage: "power") { NSApplication.shared.terminate(nil) }
            } label: {
                Image(systemName: "ellipsis.circle")
            }
            .menuStyle(.borderlessButton)
            .help("More")
            .accessibilityLabel("More actions")
        }
        .padding(.horizontal, 14)
        .padding(.top, 12)
        .padding(.bottom, 4)
        .tint(Utils.accentColor(accent))
    }

    private func openSettings() { AppDelegate.openSettingsWindow() }
}

