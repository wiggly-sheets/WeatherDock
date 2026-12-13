import Foundation

struct CurrentWeatherData {
    var dt = 0.0
    var timezone = 0
    var icon = "cloud.sun"
    var weatherCode = 3
    var isDay = true
    var temperatureC = 0.0
    var description = "No data"
    var short_desc = "No data"
    var feelsLikeC = 0.0
    var dewPointC = 0.0
    var sunrise = 0.0
    var sunset = 0.0
    var humidity = 0
    var cloudCover = 0
    var windSpeedKmh = 0.0
    var windDirection = 0
    var windGustsKmh = 0.0
    var pressureHpa = 0.0
    var uvIndex = 0.0
    var precipitationMm = 0.0
    var city = "Unknown City"

    var temperature: Int { Int(temperatureC.rounded()) }

    func getTempUnit() -> String { Utils.getTempMeasurement() }
    func getWindUnit() -> String { Utils.getSpeedMeasurement() }
    func getDate() -> String { Utils.getDate(dt: dt, timezone: timezone) }
    func getConvertedPressure() -> String { Utils.getPressureValueUnit(hPa: pressureHpa) }
    func getSunriseFormatted() -> String { Utils.getLongTimefromUnix(dt: sunrise, timezone: timezone) }
    func getSunsetFormatted() -> String { Utils.getLongTimefromUnix(dt: sunset, timezone: timezone) }
}

