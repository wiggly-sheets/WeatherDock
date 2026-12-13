import SwiftUI

struct AirPollutionView: View {
    @State private var showDetails = false

    var body: some View {
        let aq = WeatherData.shared.airPollution
        Button { showDetails.toggle() } label: {
            HStack(spacing: 8) {
                Image(systemName: aq.aqi_icon)
                VStack(alignment: .leading, spacing: 0) {
                    Text(aq.aqi > 0 ? "AQI \(aq.aqi) · \(aq.category)" : "Air quality unavailable")
                        .font(.callout.weight(.medium))
                    Text(aq.source + (!aq.dominantPollutant.isEmpty ? " · main pollutant \(aq.dominantPollutant)" : ""))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.caption2).foregroundStyle(.tertiary)
            }
            .padding(10)
            .background(.quaternary, in: RoundedRectangle(cornerRadius: 10))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .popover(isPresented: $showDetails, arrowEdge: .bottom) {
            AQPopoverView()
        }
        .contextMenu {
            Button("Show pollutant details", systemImage: "aqi.medium") { showDetails = true }
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 6)
    }
}

struct AQPopoverView: View {
    var body: some View {
        let aq = WeatherData.shared.airPollution
        let p = aq.pollutants
        let isWAQI = aq.source == "WAQI"
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(aq.aqi > 0 ? "\(aq.aqi)" : "—")
                    .font(.system(size: 34, weight: .semibold))
                VStack(alignment: .leading, spacing: 0) {
                    Text(aq.category).font(.headline)
                    Text(aq.station.isEmpty ? aq.source : "\(aq.source) · \(aq.station)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Text(isWAQI ? "Values are WAQI pollutant sub-indices." : "Values in µg/m³ from Open-Meteo CAMS.")
                .font(.caption)
                .foregroundStyle(.secondary)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 92), spacing: 8)], spacing: 8) {
                pollutant("PM2.5", p.pm25)
                pollutant("PM10", p.pm10)
                pollutant("CO", p.co)
                pollutant("O₃", p.o3)
                pollutant("NO₂", p.no2)
                pollutant("SO₂", p.so2)
                pollutant("NH₃", p.nh3)
            }
        }
        .padding(16)
        .frame(width: 360)
    }

    private func pollutant(_ name: String, _ value: Double?) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(name).font(.caption.weight(.semibold))
            Text(value.map { String(format: "%.1f", $0) } ?? "N/A")
                .font(.title3.weight(.medium))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(9)
        .background(.quaternary, in: RoundedRectangle(cornerRadius: 10))
    }
}

