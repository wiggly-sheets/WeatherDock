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
    @AppStorage("city") private var cityStored = ""
    @State private var cityText = ""
    @FocusState private var cityFocused: Bool

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                HeaderView()

                HStack(spacing: 8) {
                    Button {
                        UserDefaults.standard.set(GetDataBy.location.rawValue, forKey: "getDataBy")
                        WeatherData.shared.getAllData()
                    } label: {
                        Image(systemName: "location.fill")
                    }
                    .buttonStyle(.glass)
                    .help("Use my location")
                    .accessibilityLabel("Use my location")

                    TextField("Search city", text: $cityText)
                        .textFieldStyle(.roundedBorder)
                        .focused($cityFocused)
                        .onSubmit { submitCity() }
                        .frame(maxWidth: .infinity)

                    if WeatherData.shared.isLoading {
                        ProgressView().controlSize(.small)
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
                    DailyForecastView()
                }

                Spacer(minLength: 8)
            }
        }
        .frame(width: popoverWidth, height: Self.popoverHeight)
        .tint(Utils.accentColor(accent))
        .onAppear {
            cityText = cityStored.isEmpty ? WeatherData.shared.currentWeather.city : cityStored
        }
        .onTapGesture {
            if !cityFocused {
                cityText = WeatherData.shared.currentWeather.city
            }
        }
    }

    private static var popoverHeight: CGFloat {
        let screen = NSScreen.main?.visibleFrame.height ?? 800
        return min(820, max(520, screen - 56))
    }

    private func submitCity() {
        let name = cityText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        cityStored = name
        UserDefaults.standard.set(name, forKey: "city")
        UserDefaults.standard.set(GetDataBy.city.rawValue, forKey: "getDataBy")
        cityFocused = false
        WeatherData.shared.loadByCityName(name)
    }
}

