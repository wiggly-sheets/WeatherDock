import SwiftUI

struct AboutSettingsView: View {
    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 10) {
                        Image(systemName: "umbrella.fill")
                            .font(.largeTitle)
                            .foregroundStyle(.blue)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("WeatherDock").font(.title2.weight(.semibold))
                            Text("Menu bar weather for macOS 26").foregroundStyle(.secondary)
                        }
                    }
                    Text("Current weather, charts, rain radar and air quality in your menu bar. No account and no API key are required. Every feature is free.")
                    Text("Weather data: [Open-Meteo](https://open-meteo.com). Air quality: [WAQI](https://waqi.info) when you add a free token, otherwise Open-Meteo CAMS. Radar: [RainViewer](https://www.rainviewer.com). Tiles © OpenStreetMap contributors.")
                }
            }
            Section("Credits") {
                Text("Fork of the open-source WeatherDock by Aleksandr Stepanischev (MIT). Original project: https://github.com/AlexStepanischev/WeatherDock")
                Text("Copyright © 2022 Aleksandr Stepanischev · MIT License")
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}

