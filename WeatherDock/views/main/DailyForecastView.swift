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
                    DailyRow(day: day, dayIndex: index, timezone: tz, weekMin: weekMin(data), weekMax: weekMax(data), isToday: index == 0)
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
    var dayIndex: Int
    var timezone: Int
    var weekMin: Double
    var weekMax: Double
    var isToday: Bool

    var body: some View {
        let (weekday, monthDay) = day.getDayDate(timezone: timezone)
        Button { WeatherData.shared.selectedDayIndex = dayIndex } label: {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(isToday ? "Today" : weekday).font(.callout.weight(.medium))
                        Text(monthDay).font(.caption2).foregroundStyle(.secondary)
                    }
                    .frame(width: 88, alignment: .leading)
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
                    Text("\(Utils.displayTemp(day.temperatureMaxC))°")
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
        .contextMenu {
            Button("Show full day", systemImage: "chevron.right") { WeatherData.shared.selectedDayIndex = dayIndex }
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

struct DayDetailView: View {
    var day: DayData
    var index: Int
    var timezone: Int

    private var dayHours: [HourData] {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: timezone) ?? .gmt
        let target = cal.startOfDay(for: day.date)
        return WeatherData.shared.hourly.filter { cal.startOfDay(for: $0.date) == target }
    }

    var body: some View {
        let (weekday, monthDay) = day.getDayDate(timezone: timezone)
        let dayCount = WeatherData.shared.daily.count
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Button {
                    WeatherData.shared.selectedDayIndex = nil
                } label: {
                    Label("Back to today", systemImage: "chevron.left")
                }
                .buttonStyle(.glass)
                Spacer()
                Button {
                    if index > 0 { WeatherData.shared.selectedDayIndex = index - 1 }
                } label: {
                    Image(systemName: "chevron.left")
                }
                .buttonStyle(.glass)
                .disabled(index == 0)
                .help("Previous day")
                .accessibilityLabel("Previous day")
                Button {
                    if index + 1 < dayCount { WeatherData.shared.selectedDayIndex = index + 1 }
                } label: {
                    Image(systemName: "chevron.right")
                }
                .buttonStyle(.glass)
                .disabled(index + 1 >= dayCount)
                .help("Next day")
                .accessibilityLabel("Next day")
            }

            HStack(alignment: .top, spacing: 14) {
                Image(systemName: day.icon)
                    .font(.system(size: 52, weight: .regular))
                    .symbolRenderingMode(.multicolor)
                    .frame(width: 64)
                VStack(alignment: .leading, spacing: 2) {
                    Text(index == 0 ? "Today" : weekday)
                        .font(.title2.weight(.semibold))
                    Text(monthDay)
                        .foregroundStyle(.secondary)
                    Text(day.description)
                        .font(.title3)
                    Text("\(Utils.displayTemp(day.temperatureMinC))° – \(Utils.displayTemp(day.temperatureMaxC))°\(Utils.getTempMeasurement())")
                        .font(.system(size: 30, weight: .semibold))
                }
                Spacer()
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 10)], spacing: 10) {
                tile("thermometer.feelslike", "Feels like", "\(Utils.displayTemp(day.apparentMinC))–\(Utils.displayTemp(day.apparentMaxC))°\(Utils.getTempMeasurement())")
                tile("cloud.rain", "Precipitation", Utils.displayPrecipitation(day.precipitationSumMm))
                tile("drop", "Chance", "\(day.precipitationProbability)%")
                tile("wind", "Wind max", Utils.displayWind(day.windMaxKmh))
                tile("wind.gust", "Gusts", Utils.displayWind(day.windGustsKmh))
                tile("sun.max", "UV index max", String(format: "%.1f", day.uvMax))
                tile("sunrise", "Sunrise", day.getSunriseFormatted(timezone: timezone))
                tile("sunset", "Sunset", day.getSunsetFormatted(timezone: timezone))
            }

            if !dayHours.isEmpty {
                Divider()
                ChartsView(hourlyOverride: dayHours, chartTitle: "\(weekday) hourly chart")
                Divider()
                Text("Hourly breakdown")
                    .font(.headline)
                VStack(spacing: 5) {
                    ForEach(dayHours) { hour in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 10) {
                                Text(Utils.getTimefromUnix(dt: hour.dt, timezone: timezone))
                                    .frame(width: 62, alignment: .leading)
                                Image(systemName: hour.icon)
                                    .symbolRenderingMode(.multicolor)
                                    .frame(width: 22)
                                Text("\(Utils.displayTemp(hour.temperatureC))°")
                                    .fontWeight(.semibold)
                                    .frame(width: 38, alignment: .leading)
                                Label("\(hour.precipitationProbability)%", systemImage: "drop.fill")
                                    .foregroundStyle(hour.precipitationProbability > 0 ? Color.blue : .secondary)
                                    .frame(width: 58, alignment: .leading)
                            }
                            Text("Feels \(Utils.displayTemp(hour.apparentTemperatureC))°\(Utils.getTempMeasurement())  ·  Wind \(Utils.displayWind(hour.windKmh))  ·  Humidity \(hour.humidity)%  ·  UV \(String(format: "%.1f", hour.uvIndex))")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .font(.caption)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(.quaternary.opacity(0.55), in: RoundedRectangle(cornerRadius: 9))
                    }
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func tile(_ icon: String, _ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(label, systemImage: icon)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Text(value)
                .font(.callout.weight(.semibold))
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(9)
        .background(.quaternary, in: RoundedRectangle(cornerRadius: 10))
    }
}
