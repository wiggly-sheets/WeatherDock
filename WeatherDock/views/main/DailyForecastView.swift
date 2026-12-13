import SwiftUI

struct DailyForecastView: View {
    var body: some View {
        let data = WeatherData.shared.dailyTrimmed()
        let tz = WeatherData.shared.utcOffset
        VStack(alignment: .leading, spacing: 6) {
            Text("7-day forecast")
                .font(.headline)
                .padding(.horizontal, 14)
            VStack(spacing: 5) {
                ForEach(Array(data.enumerated()), id: \.element.id) { index, day in
                    DailyRow(day: day, timezone: tz, weekMin: weekMin(data), weekMax: weekMax(data), isToday: index == 0)
                }
            }
            .padding(.horizontal, 14)
        }
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func weekMin(_ data: [DayData]) -> Double { data.map(\.temperatureMinC).min() ?? 0 }
    private func weekMax(_ data: [DayData]) -> Double { data.map(\.temperatureMaxC).max() ?? 1 }
}

private struct DailyRow: View {
    var day: DayData
    var timezone: Int
    var weekMin: Double
    var weekMax: Double
    var isToday: Bool
    @State private var showDetails = false

    var body: some View {
        let (weekday, monthDay) = day.getDayDate(timezone: timezone)
        Button { showDetails.toggle() } label: {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(isToday ? "Today" : weekday).font(.callout.weight(.medium))
                        Text(monthDay).font(.caption2).foregroundStyle(.secondary)
                    }
                    .frame(width: 58, alignment: .leading)
                    Image(systemName: day.icon)
                        .symbolRenderingMode(.multicolor)
                        .frame(width: 26)
                    Label("\(day.precipitationProbability)%", systemImage: "drop.fill")
                        .font(.caption)
                        .foregroundStyle(day.precipitationProbability > 0 ? Color.blue : .secondary)
                        .frame(width: 52, alignment: .leading)
                    Text("\(Utils.displayTemp(day.temperatureMinC))°")
                        .foregroundStyle(.secondary)
                        .frame(width: 30, alignment: .trailing)
                    TempRangeBar(minC: day.temperatureMinC, maxC: day.temperatureMaxC, weekMin: weekMin, weekMax: weekMax)
                        .frame(maxWidth: .infinity, minHeight: 6)
                        .frame(height: 6)
                    Text("°\(Utils.displayTemp(day.temperatureMaxC))")
                        .fontWeight(.medium)
                        .frame(width: 32, alignment: .leading)
                    Image(systemName: "chevron.right")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
                Text(detailLine)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(.quaternary.opacity(0.55), in: RoundedRectangle(cornerRadius: 9))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .popover(isPresented: $showDetails, arrowEdge: .trailing) {
            DailyDetailsPopover(day: day, timezone: timezone)
        }
        .contextMenu {
            Button("Show details", systemImage: "chevron.right") { showDetails = true }
        }
    }

    private var detailLine: String {
        let parts = [
            "Feels \(Utils.displayTemp(day.apparentMinC))–\(Utils.displayTemp(day.apparentMaxC))°\(Utils.getTempMeasurement())",
            "Rain \(Utils.displayPrecipitation(day.precipitationSumMm))",
            "Wind \(Utils.displayWind(day.windMaxKmh))",
            "Gusts \(Utils.displayWind(day.windGustsKmh))",
            "UV \(String(format: "%.1f", day.uvMax))",
            "↑ \(day.getSunriseFormatted(timezone: timezone))",
            "↓ \(day.getSunsetFormatted(timezone: timezone))",
        ]
        return parts.joined(separator: "  ·  ")
    }
}

private struct TempRangeBar: View {
    var minC: Double
    var maxC: Double
    var weekMin: Double
    var weekMax: Double

    var body: some View {
        GeometryReader { geo in
            let span = max(weekMax - weekMin, 1)
            let start = CGFloat((minC - weekMin) / span) * geo.size.width
            let width = max(CGFloat((maxC - minC) / span) * geo.size.width, 6)
            ZStack(alignment: .leading) {
                Capsule().fill(Color.secondary.opacity(0.18))
                Capsule()
                    .fill(LinearGradient(colors: [.blue, .orange], startPoint: .leading, endPoint: .trailing))
                    .padding(.leading, start)
                    .frame(width: width)
            }
        }
    }
}

private struct DailyDetailsPopover: View {
    var day: DayData
    var timezone: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: day.icon).symbolRenderingMode(.multicolor)
                Text(day.description).font(.headline)
                Spacer()
                Text("\(Utils.displayTemp(day.temperatureMinC))° – \(Utils.displayTemp(day.temperatureMaxC))°\(Utils.getTempMeasurement())")
                    .fontWeight(.semibold)
            }
            Grid(alignment: .leading, horizontalSpacing: 18, verticalSpacing: 6) {
                row("thermometer.feelslike", "Feels like", "\(Utils.displayTemp(day.apparentMinC))° – \(Utils.displayTemp(day.apparentMaxC))°")
                row("sunrise", "Sunrise", day.getSunriseFormatted(timezone: timezone))
                row("sunset", "Sunset", day.getSunsetFormatted(timezone: timezone))
                row("cloud.rain", "Precipitation", "\(Utils.displayPrecipitation(day.precipitationSumMm)) · \(day.precipitationProbability)% chance")
                row("wind", "Wind", "max \(Utils.displayWind(day.windMaxKmh)) · gusts \(Utils.displayWind(day.windGustsKmh))")
                row("sun.max", "UV index", "max \(String(format: "%.1f", day.uvMax))")
                row("gauge.medium", "Pressure", Utils.getPressureValueUnit(hPa: day.pressureHpa))
            }
            .font(.callout)
        }
        .padding(16)
        .frame(width: 340)
    }

    private func row(_ icon: String, _ label: String, _ value: String) -> some View {
        GridRow {
            Label(label, systemImage: icon).foregroundStyle(.secondary)
            Text(value)
        }
    }
}

