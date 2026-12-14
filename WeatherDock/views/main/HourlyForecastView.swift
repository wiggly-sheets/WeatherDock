import SwiftUI

struct HourlyForecastView: View {
    var hoursOverride: [HourData]? = nil
    var title: String? = nil
    @State private var selectedHour: HourData?

    var body: some View {
        let data = hoursOverride ?? WeatherData.shared.hourlyTrimmed()
        let tz = WeatherData.shared.utcOffset
        VStack(alignment: .leading, spacing: 6) {
            Text(title ?? "Next 24 hours")
                .font(.headline)
                .padding(.horizontal, 14)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(data) { hour in
                        Button { selectedHour = hour } label: {
                            VStack(spacing: 5) {
                                Text(Utils.getTimefromUnix(dt: hour.dt, timezone: tz))
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                Image(systemName: hour.icon)
                                    .symbolRenderingMode(.multicolor)
                                Text("\(Utils.displayTemp(hour.temperatureC))°")
                                    .font(.caption.weight(.semibold))
                                Label("\(hour.precipitationProbability)%", systemImage: "drop.fill")
                                    .font(.caption2)
                                    .foregroundStyle(hour.precipitationProbability > 0 ? Color.blue : .secondary)
                            }
                            .frame(width: 48)
                            .padding(.vertical, 8)
                            .background(.quaternary.opacity(0.6), in: RoundedRectangle(cornerRadius: 10))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .help("Show conditions for this hour")
                        .popover(isPresented: Binding(
                            get: { selectedHour?.id == hour.id },
                            set: { if !$0 { selectedHour = nil } }
                        ), arrowEdge: .top) {
                            HourDetailsPopover(hour: hour, timezone: tz)
                        }
                        .contextMenu {
                            Button("Show hour details", systemImage: "info.circle") { selectedHour = hour }
                        }
                    }
                }
                .padding(.horizontal, 14)
            }
        }
        .padding(.vertical, 4)
    }
}

struct HourDetailsPopover: View {
    var hour: HourData
    var timezone: Int

    var body: some View {
        let (weekday, monthDay) = Utils.getDayDate(dt: hour.dt, timezone: timezone)
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Image(systemName: hour.icon)
                    .font(.system(size: 36, weight: .regular))
                    .symbolRenderingMode(.multicolor)
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(weekday) \(monthDay) · \(Utils.getLongTimefromUnix(dt: hour.dt, timezone: timezone))")
                        .font(.headline)
                        .lineLimit(1)
                    Text(Utils.wmo(code: hour.weatherCode, isDay: hour.isDay).description)
                        .foregroundStyle(.secondary)
                }
            }
            Grid(alignment: .leading, horizontalSpacing: 18, verticalSpacing: 6) {
                row("thermometer", "Temperature", Utils.displayTempString(hour.temperatureC))
                row("thermometer.feelslike", "Feels like", Utils.displayTempString(hour.apparentTemperatureC))
                row("cloud.rain", "Precipitation", "\(Utils.displayPrecipitation(hour.precipitationMm)) · \(hour.precipitationProbability)% chance")
                row("wind", "Wind", Utils.displayWind(hour.windKmh))
                row("humidity", "Humidity", "\(hour.humidity)%")
                row("sun.max", "UV index", String(format: "%.1f", hour.uvIndex))
            }
            .font(.callout)
        }
        .padding(16)
        .frame(width: 330)
    }

    private func row(_ icon: String, _ label: String, _ value: String) -> some View {
        GridRow {
            Label(label, systemImage: icon).foregroundStyle(.secondary)
            Text(value)
        }
    }
}

