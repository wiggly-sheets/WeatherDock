import SwiftUI

struct AppearanceSettingsView: View {
    @AppStorage("showTemperature") private var showTemperature = DefaultSettings.showTemperature
    @AppStorage("showTempUnit") private var showTempUnit = DefaultSettings.showTempUnit
    @AppStorage("menuBarIconStyle") private var menuBarIconStyle = DefaultSettings.menuBarIconStyle
    @AppStorage("showDescription") private var showDescription = DefaultSettings.showDescription
    @AppStorage("showCityName") private var showCityName = DefaultSettings.showCityName
    @AppStorage("showFeelsLike") private var showFeelsLike = DefaultSettings.showFeelsLike
    @AppStorage("showHumidity") private var showHumidity = DefaultSettings.showHumidity
    @AppStorage("showWind") private var showWind = DefaultSettings.showWind
    @AppStorage("showAQI") private var showAQI = DefaultSettings.showAQI
    @AppStorage("showCharts") private var showCharts = DefaultSettings.showCharts
    @AppStorage("showHourly") private var showHourly = DefaultSettings.showHourly
    @AppStorage("showDaily") private var showDaily = DefaultSettings.showDaily
    @AppStorage("showRadar") private var showRadar = DefaultSettings.showRadar
    @AppStorage("showAirQuality") private var showAirQuality = DefaultSettings.showAirQuality
    @AppStorage("chartMetric") private var chartMetric = DefaultSettings.chartMetric
    @AppStorage("accent") private var accent = DefaultSettings.accent
    @AppStorage("popoverWidth") private var popoverWidth = DefaultSettings.popoverWidth

    var body: some View {
        Form {
            Section("Menu bar button") {
                Picker("Icon style", selection: $menuBarIconStyle) {
                    Text("SF Symbols").tag("sf")
                    Text("Nerd Font").tag("nerd")
                    Text("Filled colour").tag("color")
                }
                Toggle("Show temperature", isOn: $showTemperature)
                Toggle("Show temperature unit", isOn: $showTempUnit)
                Toggle("Show short description", isOn: $showDescription)
                Toggle("Show city name", isOn: $showCityName)
                Toggle("Show feels-like temperature", isOn: $showFeelsLike)
                Toggle("Show humidity", isOn: $showHumidity)
                Toggle("Show wind", isOn: $showWind)
                Toggle("Show air quality in menu bar", isOn: $showAQI)
            }

            Section("Sections in popover") {
                Toggle("Show charts", isOn: $showCharts)
                Toggle("Show hourly strip", isOn: $showHourly)
                Toggle("Show daily forecast", isOn: $showDaily)
                Toggle("Show rain radar", isOn: $showRadar)
                Toggle("Show air quality section", isOn: $showAirQuality)
            }

            Section("Charts and accent") {
                Picker("Default chart", selection: $chartMetric) {
                    ForEach(ChartMetric.allCases) { metric in
                        Text(metric.label).tag(metric.rawValue)
                    }
                }
                Picker("Accent", selection: $accent) {
                    ForEach(AccentName.allCases) { name in
                        Text(name.rawValue.firstCapitalized).tag(name.rawValue)
                    }
                }
                Slider(value: $popoverWidth, in: 400...760, step: 10) {
                    Text("Popover width")
                } minimumValueLabel: {
                    Text("400")
                } maximumValueLabel: {
                    Text("760")
                }
                Text("\(Int(popoverWidth)) pt")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .controlSize(.mini)
        .padding()
        .onChange(of: menuBarIconStyle) { WeatherData.shared.refreshView() }
        .onChange(of: showTemperature) { WeatherData.shared.refreshView() }
        .onChange(of: showTempUnit) { WeatherData.shared.refreshView() }
        .onChange(of: showDescription) { WeatherData.shared.refreshView() }
        .onChange(of: showCityName) { WeatherData.shared.refreshView() }
        .onChange(of: showFeelsLike) { WeatherData.shared.refreshView() }
        .onChange(of: showHumidity) { WeatherData.shared.refreshView() }
        .onChange(of: showWind) { WeatherData.shared.refreshView() }
        .onChange(of: showAQI) { WeatherData.shared.refreshView() }
    }
}

