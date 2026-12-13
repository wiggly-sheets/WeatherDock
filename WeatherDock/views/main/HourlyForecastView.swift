import SwiftUI

struct HourlyForecastView: View {
    var body: some View {
        let data = WeatherData.shared.hourlyTrimmed()
        let tz = WeatherData.shared.utcOffset
        VStack(alignment: .leading, spacing: 6) {
            Text("Next 24 hours")
                .font(.headline)
                .padding(.horizontal, 14)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(data) { hour in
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
                    }
                }
                .padding(.horizontal, 14)
            }
        }
        .padding(.vertical, 4)
    }
}

