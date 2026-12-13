import Foundation

struct DayData: Identifiable {
    var id = UUID()
    var dt = 0.0
    var temperatureMaxC = 0.0
    var temperatureMinC = 0.0
    var apparentMaxC = 0.0
    var apparentMinC = 0.0
    var description = "No data"
    var sunrise = 0.0
    var sunset = 0.0
    var humidity = 0
    var windMaxKmh = 0.0
    var windGustsKmh = 0.0
    var pressureHpa = 0.0
    var precipitationProbability = 0
    var precipitationSumMm = 0.0
    var uvMax = 0.0
    var weatherCode = 3
    var icon = "cloud.sun"

    var date: Date { Date(timeIntervalSince1970: dt) }
    var temperature: Int { Int(temperatureMaxC.rounded()) }
    var temperature_night: Int { Int(temperatureMinC.rounded()) }

    func getDayDate(timezone: Int) -> (String, String) { Utils.getDayDate(dt: dt, timezone: timezone) }
    func getDate(timezone: Int) -> String { Utils.getDate(dt: dt, timezone: timezone) }
    func getTempUnit() -> String { Utils.getTempMeasurement() }
    func getSunriseFormatted(timezone: Int) -> String { Utils.getLongTimefromUnix(dt: sunrise, timezone: timezone) }
    func getSunsetFormatted(timezone: Int) -> String { Utils.getLongTimefromUnix(dt: sunset, timezone: timezone) }
}

