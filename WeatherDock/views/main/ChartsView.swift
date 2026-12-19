import SwiftUI
import Charts

enum ChartMetric: String, CaseIterable, Identifiable {
    case temperature, precipitation, precipitationAmount, wind, humidity, uv
    var id: String { rawValue }
    var label: String {
        switch self {
        case .temperature: return "Temp"
        case .precipitation: return "Precip %"
        case .precipitationAmount: return "Precip Amt"
        case .wind: return "Wind"
        case .humidity: return "Humidity"
        case .uv: return "UV"
        }
    }
    var icon: String {
        switch self {
        case .temperature: return "thermometer.medium"
        case .precipitation: return "cloud.rain"
        case .precipitationAmount: return "drop.fill"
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
        case .precipitationAmount: return .cyan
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
                if let selected = selectedHour(data) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(Utils.getLongTimefromUnix(dt: selected.dt, timezone: tz))
                            .fontWeight(.semibold)
                            .lineLimit(1)
                        HStack(spacing: 12) {
                            ForEach([ChartMetric.temperature] + metrics.filter { $0 != .temperature }) { metric in
                                Label(selectionLabel(selected, metric), systemImage: metric.icon)
                                    .fontWeight(.semibold)
                                    .foregroundStyle(metricColor(metric))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.75)
                            }
                        }
                    }
                    .font(.caption)
                    .padding(.horizontal, 14)
                }
            }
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

    private func axisTickLabel(_ metric: ChartMetric, _ value: Double) -> String {
        switch metric {
        case .temperature: return "\(Int(value.rounded()))°"
        case .precipitation: return "\(Int(value.rounded()))%"
        case .precipitationAmount: return "\(precipitationAmountText(value)) \(precipitationUnitLabel())"
        case .humidity: return "\(Int(value.rounded()))%"
        case .wind: return "\(Int(value.rounded())) \(Utils.getSpeedMeasurement())"
        case .uv: return String(format: "%.1f", value)
        }
    }

    private func rawValue(_ hour: HourData, _ metric: ChartMetric) -> Double {
        switch metric {
        case .temperature: return Double(Utils.displayTemp(hour.temperatureC))
        case .precipitation: return Double(hour.precipitationProbability)
        case .precipitationAmount: return precipitationAmountValue(hour.precipitationMm)
        case .wind: return displayWindValue(hour.windKmh)
        case .humidity: return Double(hour.humidity)
        case .uv: return hour.uvIndex
        }
    }

    @ViewBuilder
    private func chart(for data: [HourData], metrics: [ChartMetric]) -> some View {
        let ranges: [ChartMetric: (min: Double, max: Double)] = Dictionary(uniqueKeysWithValues: metrics.map { metric in
            let values = data.map { rawValue($0, metric) }
            return (metric, (values.min() ?? 0, values.max() ?? 1))
        })
        let rowHeight: CGFloat = metrics.count == 1 ? 150 : 72
        let selected = selectedHour(data)
        VStack(alignment: .leading, spacing: 10) {
            ForEach(metrics) { metric in
                let colour = metricColor(metric)
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 4) {
                        Label(metric.label, systemImage: metric.icon)
                            .foregroundStyle(colour)
                            .font(.caption2.weight(.semibold))
                        Text(rangeLabel(metric, ranges[metric]!))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Spacer()
                    }
                    Chart {
                        if metric == .precipitation || metric == .precipitationAmount {
                            ForEach(data) { hour in
                                BarMark(x: .value("Time", hour.date), y: .value("Value", rawValue(hour, metric)))
                                    .foregroundStyle(colour.opacity(0.75))
                                    .cornerRadius(3)
                            }
                        } else {
                            ForEach(data) { hour in
                                AreaMark(x: .value("Time", hour.date), y: .value("Value", rawValue(hour, metric)), series: .value("Metric", metric.label), stacking: .unstacked)
                                    .foregroundStyle(LinearGradient(colors: [colour.opacity(0.38), colour.opacity(0.03)], startPoint: .top, endPoint: .bottom))
                                    .interpolationMethod(.monotone)
                                LineMark(x: .value("Time", hour.date), y: .value("Value", rawValue(hour, metric)), series: .value("Metric", metric.label))
                                    .foregroundStyle(colour)
                                    .lineStyle(StrokeStyle(lineWidth: 2))
                                    .interpolationMethod(.monotone)
                            }
                        }
                        if let selected {
                            RuleMark(x: .value("Time", selected.date))
                                .foregroundStyle(.secondary.opacity(0.35))
                                .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
                            PointMark(x: .value("Time", selected.date), y: .value("Value", rawValue(selected, metric)))
                                .foregroundStyle(colour)
                                .symbolSize(60)
                        }
                    }
                    .chartXSelection(value: $selectedDate)
                    .chartYScale(domain: yDomain(metric, ranges[metric]!))
                    .chartXAxis {
                        if metric == metrics.last {
                            AxisMarks(values: .stride(by: .hour, count: 6)) { value in
                                AxisGridLine()
                                AxisTick()
                                AxisValueLabel(format: .dateTime.hour())
                            }
                        } else {
                            AxisMarks(values: .stride(by: .hour, count: 6)) { _ in
                                AxisGridLine()
                            }
                        }
                    }
                    .chartYAxis {
                        AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { value in
                            AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
                            .foregroundStyle(.secondary.opacity(0.25))
                            AxisTick()
                            if let v = value.as(Double.self) {
                                AxisValueLabel {
                                    Text(axisTickLabel(metric, v))
                                }
                            }
                        }
                    }
                    .font(.caption2)
                    .frame(maxWidth: .infinity)
                    .frame(height: rowHeight)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(.quaternary.opacity(0.35), in: RoundedRectangle(cornerRadius: 10))
                .clipped()
            }
        }
        .padding(.horizontal, 14)
    }

    private func yDomain(_ metric: ChartMetric, _ range: (min: Double, max: Double)) -> ClosedRange<Double> {
        if metric == .precipitation { return 0...100 }
        if metric == .precipitationAmount {
            guard range.max > 0 else { return 0...(Utils.isMetric ? 1.0 : 0.05) }
            return 0...(range.max * 1.15)
        }
        let span = range.max - range.min
        guard span > 0 else { return (range.min - 0.5)...(range.max + 0.5) }
        let minPad: Double = metric == .uv ? 0.25 : (metric == .wind ? 1.0 : 2.0)
        let pad = max(span * 0.08, minPad)
        var lo = range.min - pad
        var hi = range.max + pad
        if metric == .wind || metric == .uv { lo = max(0, lo) }
        if metric == .temperature { lo = floor(lo); hi = ceil(hi) }
        return lo...hi
    }

    private func rangeLabel(_ metric: ChartMetric, _ range: (min: Double, max: Double)) -> String {
        switch metric {
        case .temperature: return "\(Int(range.min.rounded()))–\(Int(range.max.rounded()))°\(Utils.getTempMeasurement())"
        case .precipitation: return "\(Int(range.min))–\(Int(range.max))%"
        case .precipitationAmount: return "\(precipitationAmountText(range.min))–\(precipitationAmountText(range.max)) \(precipitationUnitLabel())"
        case .wind: return "\(Int(range.min.rounded()))–\(Int(range.max.rounded())) \(Utils.getSpeedMeasurement())"
        case .humidity: return "\(Int(range.min))–\(Int(range.max))%"
        case .uv: return String(format: "%.1f–%.1f", range.min, range.max)
        }
    }

    private func precipitationAmountValue(_ mm: Double) -> Double {
        Utils.isMetric ? mm : mm / 25.4
    }

    private func precipitationUnitLabel() -> String {
        Utils.isMetric ? "mm" : "in"
    }

    private func precipitationAmountText(_ value: Double) -> String {
        String(format: Utils.isMetric ? "%.1f" : "%.2f", value)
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
        case .precipitationAmount: return Utils.displayPrecipitation(hour.precipitationMm)
        case .wind: return Utils.displayWind(hour.windKmh)
        case .humidity: return "\(hour.humidity)%"
        case .uv: return String(format: "%.1f", hour.uvIndex)
        }
    }
}

struct DailyRangeChartView: View {
    @State private var selectedDayDate: Date?

    var body: some View {
        let days = WeatherData.shared.dailyTrimmed()
        let weekLo = Double(days.map { Utils.displayTemp($0.temperatureMinC) }.min() ?? 0)
        let weekHi = Double(days.map { Utils.displayTemp($0.temperatureMaxC) }.max() ?? Int(weekLo) + 1)
        let span = max(weekHi - weekLo, 1.0)
        let pad = max(2.0, span * 0.12)
        let tempDomain = (weekLo - pad)...(weekHi + pad)
        if !days.isEmpty {
            let selectedDay = selectedDayDate.flatMap { date in days.min(by: { abs($0.date.timeIntervalSince(date)) < abs($1.date.timeIntervalSince(date)) }) } ?? days.first
            VStack(alignment: .leading, spacing: 4) {
                Text("Daily temperature range")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 14)
                Chart {
                    ForEach(days) { day in
                        BarMark(
                            x: .value("Day", day.date, unit: .day),
                            yStart: .value("Min", Utils.displayTemp(day.temperatureMinC)),
                            yEnd: .value("Max", Utils.displayTemp(day.temperatureMaxC))
                        )
                        .foregroundStyle(LinearGradient(colors: [.blue, .orange], startPoint: .bottom, endPoint: .top))
                        .cornerRadius(3)
                    }
                    if let selectedDay {
                        RuleMark(x: .value("Day", selectedDay.date, unit: .day))
                            .foregroundStyle(.secondary.opacity(0.35))
                            .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
                        PointMark(x: .value("Day", selectedDay.date, unit: .day), y: .value("Min", Utils.displayTemp(selectedDay.temperatureMinC)))
                            .foregroundStyle(.blue)
                            .symbolSize(50)
                        PointMark(x: .value("Day", selectedDay.date, unit: .day), y: .value("Max", Utils.displayTemp(selectedDay.temperatureMaxC)))
                            .foregroundStyle(.orange)
                            .symbolSize(50)
                    }
                }
                .frame(height: 90)
                .chartYScale(domain: tempDomain)
                .chartXSelection(value: $selectedDayDate)
                .chartYAxis {
                    AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { value in
                        AxisGridLine()
                            .foregroundStyle(.secondary.opacity(0.25))
                        AxisTick()
                        if let v = value.as(Double.self) {
                            AxisValueLabel { Text("\(Int(v.rounded()))°") }
                        }
                    }
                }
                .font(.caption2)
                .padding(.top, 4)
                .padding(.horizontal, 20)
                .chartXAxis {
                    AxisMarks(values: .stride(by: .day, count: 1)) { value in
                        AxisValueLabel(format: .dateTime.weekday(.abbreviated))
                    }
                }
                if let selectedDay {
                    let (wd, md) = selectedDay.getDayDate(timezone: WeatherData.shared.utcOffset)
                    let loD = Utils.displayTemp(selectedDay.temperatureMinC)
                    let hiD = Utils.displayTemp(selectedDay.temperatureMaxC)
                    Text("\(wd) \(md) · Low \(loD)° · High \(hiD)° · Variation \(hiD - loD)°")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 14)
                }
            }
        }
    }
}
