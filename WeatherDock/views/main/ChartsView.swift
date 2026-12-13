import SwiftUI
import Charts

enum ChartMetric: String, CaseIterable, Identifiable {
    case temperature, precipitation, wind, humidity, uv
    var id: String { rawValue }
    var label: String {
        switch self {
        case .temperature: return "Temp"
        case .precipitation: return "Precip"
        case .wind: return "Wind"
        case .humidity: return "Humidity"
        case .uv: return "UV"
        }
    }
}

struct ChartsView: View {
    @AppStorage("chartMetric") private var metricRaw = DefaultSettings.chartMetric
    @AppStorage("accent") private var accent = DefaultSettings.accent
    @State private var selectedDate: Date?

    var body: some View {
        let data = WeatherData.shared.hourlyNext(48)
        let tz = WeatherData.shared.utcOffset
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Forecast charts")
                    .font(.headline)
                Spacer()
                Picker("Metric", selection: $metricRaw) {
                    ForEach(ChartMetric.allCases) { m in
                        Text(m.label).tag(m.rawValue)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 260)
            }
            .padding(.horizontal, 14)

            if data.isEmpty {
                ContentUnavailableView("No chart data", systemImage: "chart.line.uptrend.xyaxis")
                    .frame(height: 120)
            } else {
                chart(for: data, metric: ChartMetric(rawValue: metricRaw) ?? .temperature)
                    .frame(height: 150)
                    .padding(.horizontal, 14)
                if let selected = selectedHour(data) {
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 12) {
                            Text(Utils.getLongTimefromUnix(dt: selected.dt, timezone: tz)).lineLimit(1)
                            Text(Utils.displayTempString(selected.temperatureC)).fontWeight(.semibold).lineLimit(1)
                        }
                        HStack(spacing: 12) {
                            Label("\(selected.precipitationProbability)%", systemImage: "drop.fill").foregroundStyle(.secondary).lineLimit(1)
                            Label(Utils.displayWind(selected.windKmh), systemImage: "wind").foregroundStyle(.secondary).lineLimit(1)
                            Label("UV \(String(format: "%.1f", selected.uvIndex))", systemImage: "sun.max").foregroundStyle(.secondary).lineLimit(1)
                        }
                    }
                    .font(.caption)
                    .padding(.horizontal, 14)
                }
            }
            dailyRangeChart()
        }
        .padding(.vertical, 4)
    }

    private func selectedHour(_ data: [HourData]) -> HourData? {
        guard let date = selectedDate else { return data.first }
        return data.min(by: { abs($0.date.timeIntervalSince(date)) < abs($1.date.timeIntervalSince(date)) })
    }

    @ViewBuilder
    private func chart(for data: [HourData], metric: ChartMetric) -> some View {
        let accentColor = Utils.accentColor(accent)
        Chart(data) { hour in
            switch metric {
            case .temperature:
                AreaMark(x: .value("Time", hour.date), y: .value("Temp", Utils.displayTemp(hour.temperatureC)))
                    .foregroundStyle(accentColor.opacity(0.25))
                LineMark(x: .value("Time", hour.date), y: .value("Temp", Utils.displayTemp(hour.temperatureC)))
                    .foregroundStyle(accentColor)
                BarMark(x: .value("Time", hour.date), y: .value("Precip %", hour.precipitationProbability))
                    .foregroundStyle(Color.blue.opacity(0.18))
            case .precipitation:
                BarMark(x: .value("Time", hour.date), y: .value("Chance %", hour.precipitationProbability))
                    .foregroundStyle(Color.blue.opacity(0.7))
                    .cornerRadius(2)
                LineMark(x: .value("Time", hour.date), y: .value("Amount mm", hour.precipitationMm))
                    .foregroundStyle(Color.cyan)
            case .wind:
                AreaMark(x: .value("Time", hour.date), y: .value("Wind", displayWindValue(hour.windKmh)))
                    .foregroundStyle(accentColor.opacity(0.25))
                LineMark(x: .value("Time", hour.date), y: .value("Wind", displayWindValue(hour.windKmh)))
                    .foregroundStyle(accentColor)
            case .humidity:
                AreaMark(x: .value("Time", hour.date), y: .value("Humidity %", hour.humidity))
                    .foregroundStyle(Color.teal.opacity(0.25))
                LineMark(x: .value("Time", hour.date), y: .value("Humidity %", hour.humidity))
                    .foregroundStyle(Color.teal)
            case .uv:
                AreaMark(x: .value("Time", hour.date), y: .value("UV", hour.uvIndex))
                    .foregroundStyle(Color.orange.opacity(0.25))
                LineMark(x: .value("Time", hour.date), y: .value("UV", hour.uvIndex))
                    .foregroundStyle(Color.orange)
            }
            if let selected = selectedHour(data) {
                RuleMark(x: .value("Time", selected.date))
                    .foregroundStyle(.secondary.opacity(0.6))
                    .annotation(position: .top, alignment: annotationAlignment(for: selected, in: data), spacing: 4) {
                        Text(selectionLabel(selected, metric))
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(.quaternary, in: RoundedRectangle(cornerRadius: 6))
                    }
            }
        }
        .chartXSelection(value: $selectedDate)
        .chartXAxis {
            AxisMarks(values: .stride(by: .hour, count: 6)) { value in
                AxisGridLine()
                AxisValueLabel(format: .dateTime.hour())
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading) { _ in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
                AxisValueLabel()
            }
        }
    }

    private func displayWindValue(_ kmh: Double) -> Double {
        switch Utils.getSpeedMeasurement() {
        case "km/h": return kmh
        case "m/s": return kmh / 3.6
        default: return kmh * 0.621371
        }
    }

    private func selectionLabel(_ hour: HourData, _ metric: ChartMetric) -> String {
        switch metric {
        case .temperature: return Utils.displayTempString(hour.temperatureC)
        case .precipitation: return "\(hour.precipitationProbability)%"
        case .wind: return Utils.displayWind(hour.windKmh)
        case .humidity: return "\(hour.humidity)%"
        case .uv: return String(format: "%.1f", hour.uvIndex)
        }
    }

    private func annotationAlignment(for selected: HourData, in data: [HourData]) -> Alignment {
        guard let first = data.first?.date, let last = data.last?.date, last > first else { return .center }
        let fraction = selected.date.timeIntervalSince(first) / last.timeIntervalSince(first)
        if fraction > 0.66 { return .trailing }
        if fraction < 0.33 { return .leading }
        return .center
    }

    @ViewBuilder
    private func dailyRangeChart() -> some View {
        let days = WeatherData.shared.dailyTrimmed()
        if !days.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                Text("Daily temperature range")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 14)
                Chart(days) { day in
                    BarMark(
                        x: .value("Day", day.date, unit: .day),
                        yStart: .value("Min", Utils.displayTemp(day.temperatureMinC)),
                        yEnd: .value("Max", Utils.displayTemp(day.temperatureMaxC))
                    )
                    .foregroundStyle(LinearGradient(colors: [.blue, .orange], startPoint: .bottom, endPoint: .top))
                    .cornerRadius(3)
                }
                .frame(height: 90)
                .padding(.horizontal, 20)
                .chartXAxis {
                    AxisMarks(values: .stride(by: .day, count: 1)) { value in
                        AxisValueLabel(format: .dateTime.weekday(.abbreviated))
                    }
                }
            }
        }
    }
}

