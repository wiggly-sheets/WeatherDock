import SwiftUI
import ServiceManagement

struct GeneralSettingsView: View {
    @AppStorage("unitsOfMeasurement") private var unitsOfMeasurement = DefaultSettings.unitsOfMeasurement
    @AppStorage("windUnit") private var windUnit = DefaultSettings.windUnit
    @AppStorage("pressureUnit") private var pressureUnit = DefaultSettings.pressureUnit
    @AppStorage("timeFormat") private var timeFormat = DefaultSettings.timeFormat
    @AppStorage("refreshIntervalMinutes") private var refreshIntervalMinutes = DefaultSettings.refreshIntervalMinutes
    @AppStorage("waqiToken") private var waqiToken = DefaultSettings.waqiToken
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled

    var body: some View {
        Form {
            Section("Units") {
                Picker("Measurement", selection: $unitsOfMeasurement) {
                    Text("Imperial").tag(UnitsOfMeasurement.imperial.rawValue)
                    Text("Metric").tag(UnitsOfMeasurement.metric.rawValue)
                }
                Picker("Wind", selection: $windUnit) {
                    Text("Automatic").tag("auto")
                    Text("km/h").tag("kmh")
                    Text("m/s").tag("ms")
                    Text("mph").tag("mph")
                }
                Picker("Pressure", selection: $pressureUnit) {
                    ForEach(PressureUnits.allCases) { unit in
                        Text(unit.rawValue).tag(unit.rawValue)
                    }
                }
                Picker("Time format", selection: $timeFormat) {
                    Text("12-hour").tag(TimeFormat.twelve.rawValue)
                    Text("24-hour").tag(TimeFormat.twentyfour.rawValue)
                }
            }
            .onChange(of: unitsOfMeasurement) { WeatherData.shared.refreshView() }
            .onChange(of: windUnit) { WeatherData.shared.refreshView() }
            .onChange(of: pressureUnit) { WeatherData.shared.refreshView() }
            .onChange(of: timeFormat) { WeatherData.shared.refreshView() }

            Section("Refresh") {
                Picker("Update every", selection: $refreshIntervalMinutes) {
                    Text("15 minutes").tag(15)
                    Text("30 minutes").tag(30)
                    Text("1 hour").tag(60)
                    Text("3 hours").tag(180)
                }
            }
            .onChange(of: refreshIntervalMinutes) { WeatherData.shared.rescheduleTimer() }

            Section("Services") {
                SecureField("WAQI token (optional)", text: $waqiToken)
                Text("Free token from aqicn.org/data-platform/token. Without a token, air quality uses Open-Meteo CAMS. The demo token always returns Shanghai and is ignored.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Toggle("Launch WeatherDock at login", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { setLaunchAtLogin(launchAtLogin) }
            }
            .onChange(of: waqiToken) {
                Task { @MainActor in
                    await WeatherData.shared.load(latitude: WeatherData.shared.latitude, longitude: WeatherData.shared.longitude, cityName: WeatherData.shared.currentWeather.city)
                }
            }
        }
        .formStyle(.grouped)
        .controlSize(.mini)
        .padding()
    }

    private func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            launchAtLogin = SMAppService.mainApp.status == .enabled
        }
    }
}

