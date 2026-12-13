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
    var icon: String {
        switch self {
        case .temperature: return "thermometer.medium"
        case .precipitation: return "cloud.rain"
        case .wind: return "wind"
        case .humidity: return "humidity"
        case .uv: return "sun.max"
        }
    }
}

struct ChartsView: View {
    var hourlyOverride: [HourData]? = nil
    var chartTitle: String = "Forecast charts"
    @AppStorage("chartMetric") private var legacyMetricRaw = DefaultSettings.chartMetric
    @AppStorage("chartMetricsCSV") private var metricsCSV = ""
    @AppStorage("accent") private var accent = DefaultSettings.accent
    @State private var selectedDate: Date?

    private var selectedMetrics: [ChartMetric] {
        let stored = metricsCSV.split(separator: ",").compactMap { ChartMetric(rawValue: String($0)) }
        let chosen = stored.isEmpty ? [ChartMetric(rawValue: legacyMetricRaw) ?? .temperature] : stored
        return ChartMetric.allCases.filter { chosen.contains($0) }
    }

    private func toggleMetric(_ metric: ChartMetric) {
        var set = Set(selectedMetrics)
        if set.contains(metric) {
            if set.count > 1 { set.remove(metric) }
        } else {
            set.insert(metric)
        }
        metricsCSV = ChartMetric.allCases.filter { set.contains($0) }.map(\.rawValue).joined(separator: ",")
    }

    private func metricColor(_ metric: ChartMetric) -> Color {
        switch metric {
        case .temperature: return Utils.accentColor(accent)
        case .precipitation: return .blue
        case .wind: return .teal
        case .humidity: return .indigo
        case .uv: return .orange
        }
    }

    var body: some View {
        let data = hourlyOverride ?? WeatherData.shared.hourlyNext(48)
        let tz = WeatherData.shared.utcOffset
        let metrics = selectedMetrics
        VStack(alignment: .leading, spacing: 8) {
            Text(chartTitle)
                .font(.headline)
                .padding(.horizontal, 14)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(ChartMetric.allCases) { metric in
                        metricChip(metric, active: metrics.contains(metric))
                    }
                }
                .padding(.horizontal, 14)
            }

            if data.isEmpty {
                ContentUnavailableView("No chart data", systemImage: "chart.line.uptrend.xyaxis")
                    .frame(height: 120)
            } else {
                chart(for: data, metrics: metrics)
                    .frame(maxWidth: .infinity, minHeight: 150, maxHeight: 150)
                    .padding(.horizontal, 48)
                if metrics.count > 1, let anchor = metrics.first(where: { $0 != .precipitation }) {
                    Text("Shaded: \(anchor.label) · series scaled to own range — tap chart for exact values")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 14)
                }
                if let selected = selectedHour(data) {
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 12) {
                            Text(Utils.getLongTimefromUnix(dt: selected.dt, timezone: tz)).lineLimit(1)
                            if metrics.contains(.temperature) {
                                Text(Utils.displayTempString(selected.temperatureC)).fontWeight(.semibold).lineLimit(1)
                            } else if let first = metrics.first {
                                Text(selectionLabel(selected, first)).fontWeight(.semibold).lineLimit(1)
                            }
                        }
                        let extras = metrics.filter { $0 != .temperature }
                        if !extras.isEmpty {
                            HStack(spacing: 12) {
                                ForEach(extras) { metric in
                                    Label(selectionLabel(selected, metric), systemImage: metric.icon)
                                        .foregroundStyle(metricColor(metric))
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.75)
                                }
                            }
                        }
                    }
                    .font(.caption)
                    .padding(.horizontal, 14)
                }
            }
            if hourlyOverride == nil { dailyRangeChart() }
        }
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
    }


    @ViewBuilder
    private func metricChip(_ metric: ChartMetric, active: Bool) -> some View {
        let label = Label(metric.label, systemImage: metric.icon)
        let accessibility = "\(metric.label), \(active ? "on" : "off")"
        if active {
            Button { toggleMetric(metric) } label: { label }
                .buttonStyle(.borderedProminent)
                .tint(metricColor(metric))
                .controlSize(.small)
                .accessibilityLabel(accessibility)
        } else {
            Button { toggleMetric(metric) } label: { label }
                .buttonStyle(.bordered)
                .tint(metricColor(metric))
                .controlSize(.small)
                .accessibilityLabel(accessibility)
        }
    }

    private func selectedHour(_ data: [HourData]) -> HourData? {
        guard let date = selectedDate else { return data.first }
        return data.min(by: { abs($0.date.timeIntervalSince(date)) < abs($1.date.timeIntervalSince(date)) })
    }

    private func rawValue(_ hour: HourData, _ metric: ChartMetric) -> Double {
        switch metric {
        case .temperature: return Double(Utils.displayTemp(hour.temperatureC))
        case .precipitation: return Double(hour.precipitationProbability)
        case .wind: return displayWindValue(hour.windKmh)
        case .humidity: return Double(hour.humidity)
        case .uv: return hour.uvIndex
        }
    }

    private func normalizedValue(_ hour: HourData, _ metric: ChartMetric, ranges: [ChartMetric: (min: Double, max: Double)]) -> Double {
        guard let range = ranges[metric] else { return 0 }
        let span = range.max - range.min
        return span > 0 ? (rawValue(hour, metric) - range.min) / span * 100 : (metric == .precipitation ? 0 : 50)
    }

    @ViewBuilder
    private func chart(for data: [HourData], metrics: [ChartMetric]) -> some View {
        let ranges: [ChartMetric: (min: Double, max: Double)] = Dictionary(uniqueKeysWithValues: metrics.map { metric in
            let values = data.map { rawValue($0, metric) }
            return (metric, (values.min() ?? 0, values.max() ?? 1))
        })
        let anchor = metrics.first { $0 != .precipitation }
        Chart {
            if let anchor {
                ForEach(data) { hour in
                    AreaMark(x: .value("Time", hour.date), y: .value("Value", normalizedValue(hour, anchor, ranges: ranges)))
                        .foregroundStyle(metricColor(anchor).opacity(0.18))
                }
            }
            if metrics.contains(.precipitation) {
                ForEach(data) { hour in
                    BarMark(x: .value("Time", hour.date), y: .value("Value", normalizedValue(hour, .precipitation, ranges: ranges)))
                        .foregroundStyle(metricColor(.precipitation).opacity(0.45))
                        .cornerRadius(2)
                }
            }
            ForEach(metrics.filter { $0 != .precipitation }) { metric in
                ForEach(data) { hour in
                    LineMark(x: .value("Time", hour.date), y: .value("Value", normalizedValue(hour, metric, ranges: ranges)))
                        .foregroundStyle(metricColor(metric))
                        .lineStyle(StrokeStyle(lineWidth: 2))
                }
            }
            if let selected = selectedHour(data) {
                RuleMark(x: .value("Time", selected.date))
                    .foregroundStyle(.secondary.opacity(0.6))
            }
        }
        .chartXSelection(value: $selectedDate)
        .chartYScale(domain: 0...100)
        .chartXAxis {
            AxisMarks(values: .stride(by: .hour, count: 6)) { value in
                AxisGridLine()
                AxisValueLabel(format: .dateTime.hour())
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading) { _ in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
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
