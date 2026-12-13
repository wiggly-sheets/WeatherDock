import SwiftUI

struct CurrentWeatherView: View {
    var body: some View {
        let w = WeatherData.shared.currentWeather
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: w.icon)
                    .font(.system(size: 52, weight: .regular))
                    .symbolRenderingMode(.multicolor)
                    .frame(width: 64)
                VStack(alignment: .leading, spacing: 2) {
                    Text(Utils.displayTempString(w.temperatureC))
                        .font(.system(size: 38, weight: .semibold))
                    Text(w.description)
                        .font(.title3)
                    Text(w.city)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    metric("thermometer.feelslike", "Feels like", Utils.displayTempString(w.feelsLikeC))
                    metric("sunrise", "Sunrise", w.getSunriseFormatted())
                    metric("sunset", "Sunset", w.getSunsetFormatted())
                }
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 10)], spacing: 10) {
                tile("humidity", "Humidity", "\(w.humidity)%")
                tile("wind", "Wind", Utils.displayWind(w.windSpeedKmh))
                tile("gauge.medium", "Pressure", w.getConvertedPressure())
                tile("sun.max", "UV index", String(format: "%.1f", w.uvIndex))
                tile("cloud.drizzle", "Precipitation", Utils.displayPrecipitation(w.precipitationMm))
                tile("cloud", "Cloud cover", "\(w.cloudCover)%")
                tile("drop", "Dew point", Utils.displayTempString(w.dewPointC))
                tile("wind.gust", "Gusts", Utils.displayWind(w.windGustsKmh))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
    }

    private func metric(_ icon: String, _ label: String, _ value: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon).foregroundStyle(.secondary)
            Text(label).foregroundStyle(.secondary)
            Text(value).fontWeight(.medium)
        }
        .font(.caption)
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

