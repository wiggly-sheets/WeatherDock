import SwiftUI
import AppKit

@MainActor
final class MenuBarFontPanelController: NSObject, NSFontChanging {
    static let shared = MenuBarFontPanelController()

    func showPanel() {
        let manager = NSFontManager.shared
        manager.target = self
        manager.action = #selector(changeFont(_:))
        let font = Utils.menuBarFont()
        manager.setSelectedFont(font, isMultiple: false)
        NSFontPanel.shared.setPanelFont(font, isMultiple: false)
        manager.orderFrontFontPanel(self)
    }

    @objc func changeFont(_ sender: NSFontManager?) {
        guard let sender else { return }
        let font = sender.convert(Utils.menuBarFont())
        UserDefaults.standard.set(font.fontName, forKey: "menuBarFontName")
        UserDefaults.standard.set(Double(font.pointSize), forKey: "menuBarFontSize")
        WeatherData.shared.refreshView()
    }

    func validModesForFontPanel(_ fontPanel: NSFontPanel) -> NSFontPanel.ModeMask {
        [.face, .size]
    }
}

struct AppearanceSettingsView: View {
    @AppStorage("showTemperature") private var showTemperature = DefaultSettings.showTemperature
    @AppStorage("showTempUnit") private var showTempUnit = DefaultSettings.showTempUnit
    @AppStorage("menuBarIconType") private var menuBarIconType = DefaultSettings.menuBarIconType
    @AppStorage("menuBarIconColor") private var menuBarIconColor = DefaultSettings.menuBarIconColor
    @AppStorage("menuBarIconSize") private var menuBarIconSize = DefaultSettings.menuBarIconSize
    @AppStorage("menuBarFontName") private var menuBarFontName = DefaultSettings.menuBarFontName
    @AppStorage("menuBarFontSize") private var menuBarFontSize = DefaultSettings.menuBarFontSize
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
    @AppStorage("accent") private var accent = DefaultSettings.accent
    @AppStorage("popoverWidth") private var popoverWidth = DefaultSettings.popoverWidth
    @AppStorage("themeOverride") private var themeOverride = DefaultSettings.themeOverride
    @AppStorage("popoverMaterial") private var popoverMaterial = DefaultSettings.popoverMaterial

    var body: some View {
        Form {
            Section("Theme") {
                Picker("Theme", selection: $themeOverride) {
                    Text("Auto").tag("auto")
                    Text("Light").tag("light")
                    Text("Dark").tag("dark")
                }
                .pickerStyle(.segmented)
            }

            Section("Popover background") {
                Picker("Popover background", selection: $popoverMaterial) {
                    Text("Liquid Glass").tag("glass")
                    Text("Translucent").tag("translucent")
                    Text("Solid").tag("solid")
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }

            Section("Menu bar button") {
                Picker("Icon type", selection: $menuBarIconType) {
                    Text("SF Symbols").tag("sf")
                    Text("Nerd Font").tag("nerd")
                    Text("Filled").tag("filled")
                }
                Picker("Icon colour", selection: $menuBarIconColor) {
                    Text("Monochrome").tag("mono")
                    Text("Colour").tag("color")
                }
                Picker("Icon size", selection: $menuBarIconSize) {
                    Text("Small").tag(MenuBarIconSize.small.rawValue)
                    Text("Medium").tag(MenuBarIconSize.medium.rawValue)
                    Text("Large").tag(MenuBarIconSize.large.rawValue)
                }
                LabeledContent("Text font") {
                    HStack {
                        Text(fontLabel)
                            .foregroundStyle(.secondary)
                        Button("Choose…") { MenuBarFontPanelController.shared.showPanel() }
                        if !menuBarFontName.isEmpty {
                            Button("Reset") {
                                menuBarFontName = ""
                                menuBarFontSize = DefaultSettings.menuBarFontSize
                                WeatherData.shared.refreshView()
                            }
                        }
                    }
                }
                Toggle("Temperature", isOn: $showTemperature)
                Toggle("Temperature unit", isOn: $showTempUnit)
                Toggle("Description", isOn: $showDescription)
                Toggle("City name", isOn: $showCityName)
                Toggle("Feels like", isOn: $showFeelsLike)
                Toggle("Humidity", isOn: $showHumidity)
                Toggle("Wind", isOn: $showWind)
                Toggle("Air quality", isOn: $showAQI)
            }

            Section("Sections in popover") {
                Toggle("Charts", isOn: $showCharts)
                Toggle("Hourly strip", isOn: $showHourly)
                Toggle("Daily forecast", isOn: $showDaily)
                Toggle("Rain radar", isOn: $showRadar)
                Toggle("Air quality", isOn: $showAirQuality)
            }

            Section("Charts and accent") {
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
        .onChange(of: menuBarIconType) { WeatherData.shared.refreshView() }
        .onChange(of: menuBarIconColor) { WeatherData.shared.refreshView() }
        .onChange(of: menuBarIconSize) { WeatherData.shared.refreshView() }
        .onChange(of: menuBarFontName) { WeatherData.shared.refreshView() }
        .onChange(of: menuBarFontSize) { WeatherData.shared.refreshView() }
        .onChange(of: showTemperature) { WeatherData.shared.refreshView() }
        .onChange(of: showTempUnit) { WeatherData.shared.refreshView() }
        .onChange(of: showDescription) { WeatherData.shared.refreshView() }
        .onChange(of: showCityName) { WeatherData.shared.refreshView() }
        .onChange(of: showFeelsLike) { WeatherData.shared.refreshView() }
        .onChange(of: showHumidity) { WeatherData.shared.refreshView() }
        .onChange(of: showWind) { WeatherData.shared.refreshView() }
        .onChange(of: showAQI) { WeatherData.shared.refreshView() }
    }

    private var fontLabel: String {
        let font = Utils.menuBarFont()
        return "\(font.displayName ?? font.fontName) \(Int(font.pointSize)) pt"
    }
}

