import SwiftUI
import AppKit

struct MainView: View {
    @AppStorage("popoverWidth") private var popoverWidth = DefaultSettings.popoverWidth
    @AppStorage("showCharts") private var showCharts = DefaultSettings.showCharts
    @AppStorage("showHourly") private var showHourly = DefaultSettings.showHourly
    @AppStorage("showDaily") private var showDaily = DefaultSettings.showDaily
    @AppStorage("showRadar") private var showRadar = DefaultSettings.showRadar
    @AppStorage("showAirQuality") private var showAirQuality = DefaultSettings.showAirQuality
    @AppStorage("accent") private var accent = DefaultSettings.accent
    @AppStorage("themeOverride") private var themeOverride = DefaultSettings.themeOverride
    @AppStorage("popoverMaterial") private var popoverMaterial = DefaultSettings.popoverMaterial
    @AppStorage("city") private var cityStored = ""
    @State private var cityText = ""
    @State private var showSearch = false
    @FocusState private var cityFocused: Bool

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                HeaderView()

                VStack(alignment: .leading, spacing: 6) {
                    Menu {
                        Button {
                            UserDefaults.standard.set(GetDataBy.location.rawValue, forKey: "getDataBy")
                            WeatherData.shared.getAllData()
                        } label: {
                            Label("My Location", systemImage: "location.fill")
                        }
                        if !WeatherData.shared.savedLocations.isEmpty {
                            Divider()
                            Section("Saved Locations") {
                                ForEach(WeatherData.shared.savedLocations) { loc in
                                    Menu {
                                        Button { selectSaved(loc) } label: {
                                            Label("Show", systemImage: "mappin")
                                        }
                                        Button(role: .destructive) { WeatherData.shared.removeSavedLocation(loc) } label: {
                                            Label("Remove Saved Location", systemImage: "trash")
                                        }
                                    } label: {
                                        Label(loc.name, systemImage: isCurrent(loc) ? "checkmark" : "mappin")
                                    }
                                }
                            }
                            Button(role: .destructive) { WeatherData.shared.removeAllSavedLocations() } label: {
                                Label("Remove All Saved Locations", systemImage: "trash.slash")
                            }
                        }
                        Divider()
                        Button {
                            showSearch = true
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { cityFocused = true }
                        } label: {
                            Label("Search city…", systemImage: "magnifyingglass")
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "location.fill")
                            Text(WeatherData.shared.currentWeather.city).lineLimit(1)
                            Spacer()
                            if WeatherData.shared.isLoading { ProgressView().controlSize(.mini) }
                            Image(systemName: "chevron.down").font(.caption2).foregroundStyle(.secondary)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(.quaternary, in: RoundedRectangle(cornerRadius: 8))
                        .contentShape(Rectangle())
                    }
                    .menuStyle(.borderlessButton)
                    .accessibilityLabel("Location: \(WeatherData.shared.currentWeather.city)")

                    if showSearch {
                        HStack(spacing: 6) {
                            TextField("City name", text: $cityText)
                                .textFieldStyle(.roundedBorder)
                                .focused($cityFocused)
                                .onSubmit { submitCity() }
                            Button("Go") { submitCity() }.buttonStyle(.glass)
                            Button { showSearch = false } label: {
                                Image(systemName: "xmark.circle.fill")
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Cancel search")
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 4)

                if let error = WeatherData.shared.errorMessage, !error.isEmpty {
                    Label(error, systemImage: "exclamationmark.triangle")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 14)
                        .padding(.bottom, 4)
                }

                if let idx = WeatherData.shared.selectedDayIndex,
                   WeatherData.shared.daily.indices.contains(idx) {
                    DayDetailView(day: WeatherData.shared.daily[idx], index: idx, timezone: WeatherData.shared.utcOffset)
                } else {
                CurrentWeatherView()

                if showAirQuality {
                    Divider().padding(.horizontal, 14)
                    AirPollutionView()
                }

                if showCharts {
                    Divider().padding(.horizontal, 14)
                    ChartsView()
                }

                if showHourly {
                    Divider().padding(.horizontal, 14)
                    HourlyForecastView()
                }

                if showRadar {
                    Divider().padding(.horizontal, 14)
                    RadarView()
                }

                if showDaily {
                    Divider().padding(.horizontal, 14)
                    DailyRangeChartView()
                    DailyForecastView()
                }
                }

                Spacer(minLength: 8)
            }
            .frame(width: popoverWidth, alignment: .topLeading)
        }
        .frame(width: popoverWidth, height: Self.popoverHeight)
        .tint(Utils.accentColor(accent))
        .preferredColorScheme(Utils.colorScheme(for: themeOverride))
        .background(popoverBackground)
        .onAppear {
            cityText = cityStored.isEmpty ? WeatherData.shared.currentWeather.city : cityStored
        }
        .onTapGesture {
            if !cityFocused {
                cityText = WeatherData.shared.currentWeather.city
            }
        }
    }

    @ViewBuilder
    private var popoverBackground: some View {
        switch popoverMaterial {
        case "solid":
            Color(nsColor: .windowBackgroundColor)
        case "translucent":
            VisualEffectView(material: .popover)
        default:
            Color.clear
        }
    }

    private static var popoverHeight: CGFloat {
        let screen = NSScreen.main?.visibleFrame.height ?? 800
        return min(820, max(520, screen - 56))
    }

    private func isCurrent(_ loc: SavedLocation) -> Bool {
        abs(loc.latitude - WeatherData.shared.latitude) < 0.05 && abs(loc.longitude - WeatherData.shared.longitude) < 0.05
    }

    private func selectSaved(_ loc: SavedLocation) {
        cityStored = loc.name
        UserDefaults.standard.set(loc.name, forKey: "city")
        UserDefaults.standard.set(GetDataBy.city.rawValue, forKey: "getDataBy")
        Task { @MainActor in
            await WeatherData.shared.load(latitude: loc.latitude, longitude: loc.longitude, cityName: loc.name)
        }
    }

    private func submitCity() {
        let name = cityText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        cityStored = name
        UserDefaults.standard.set(name, forKey: "city")
        UserDefaults.standard.set(GetDataBy.city.rawValue, forKey: "getDataBy")
        cityFocused = false
        showSearch = false
        WeatherData.shared.loadByCityName(name)
    }
}


private struct VisualEffectView: NSViewRepresentable {
    let material: NSVisualEffectView.Material
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = .behindWindow
        view.state = .active
        return view
    }
    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
}
