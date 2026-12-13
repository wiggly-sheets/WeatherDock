import Foundation

struct HourData: Identifiable {
    var id = UUID()
    var dt = 0.0
    var temperatureC = 0.0
    var apparentTemperatureC = 0.0
    var precipitationProbability = 0
    var precipitationMm = 0.0
    var icon = "cloud.sun"
    var weatherCode = 3
    var isDay = true
    var humidity = 0
    var windKmh = 0.0
    var uvIndex = 0.0

    var date: Date { Date(timeIntervalSince1970: dt) }
    var temperature: Int { Int(temperatureC.rounded()) }

    func getTempUnit() -> String { Utils.getTempMeasurement() }
    func getTimeFormatted(timezone: Int) -> String { Utils.getTimefromUnix(dt: dt, timezone: timezone) }
}

