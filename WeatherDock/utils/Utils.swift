import SwiftUI

struct Utils {
    static var unitsOfMeasurement: String {
        UserDefaults.standard.string(forKey: "unitsOfMeasurement") ?? DefaultSettings.unitsOfMeasurement
    }
    static var pressureUnit: String {
        UserDefaults.standard.string(forKey: "pressureUnit") ?? DefaultSettings.pressureUnit
    }
    static var timeFormat: String {
        UserDefaults.standard.string(forKey: "timeFormat") ?? DefaultSettings.timeFormat
    }
    static var windUnitSetting: String {
        UserDefaults.standard.string(forKey: "windUnit") ?? DefaultSettings.windUnit
    }

    static var isMetric: Bool { unitsOfMeasurement == UnitsOfMeasurement.metric.rawValue }

    static func getTempMeasurement() -> String { isMetric ? "C" : "F" }

    static func displayTemp(_ celsius: Double) -> Int {
        Int((isMetric ? celsius : celsius * 9 / 5 + 32).rounded())
    }

    static func displayTempString(_ celsius: Double) -> String {
        "\(displayTemp(celsius))°\(getTempMeasurement())"
    }

    static func getSpeedMeasurement() -> String {
        switch windUnitSetting {
        case "kmh": return "km/h"
        case "ms": return "m/s"
        case "mph": return "mph"
        default: return isMetric ? "km/h" : "mph"
        }
    }

    static func displayWind(_ kmh: Double) -> String {
        let unit = getSpeedMeasurement()
        let value: Double
        switch unit {
        case "km/h": value = kmh
        case "m/s": value = kmh / 3.6
        default: value = kmh * 0.621371
        }
        return "\(Int(value.rounded())) \(unit)"
    }

    static func displayPrecipitation(_ mm: Double) -> String {
        if isMetric {
            return mm < 0.05 ? "0 mm" : String(format: "%.1f mm", mm)
        }
        let inches = mm / 25.4
        return inches < 0.01 ? "0 in" : String(format: "%.2f in", inches)
    }

    static func getPressureValueUnit(hPa: Double) -> String {
        if pressureUnit == PressureUnits.inHg.rawValue {
            return String(format: "%.2f inHg", hPa / 33.8639)
        } else if pressureUnit == PressureUnits.mmHg.rawValue {
            return "\(Int((hPa / 1.33322).rounded())) mmHg"
        }
        return "\(Int(hPa.rounded())) hPa"
    }

    static func accentColor(_ name: String) -> Color {
        switch AccentName(rawValue: name) {
        case .blue: return .blue
        case .teal: return .teal
        case .orange: return .orange
        case .purple: return .purple
        case .pink: return .pink
        case .indigo: return .indigo
        default: return .blue
        }
    }

    static func accentNameColor() -> Color { accentColor(UserDefaults.standard.string(forKey: "accent") ?? DefaultSettings.accent) }

    static func getTimefromUnix(dt: Double, timezone: Int) -> String {
        let date = Date(timeIntervalSince1970: dt)
        var f24 = Date.FormatStyle().hour(.twoDigits(amPM: .omitted)).minute(.twoDigits)
        f24.timeZone = TimeZone(secondsFromGMT: timezone) ?? .gmt
        var f12 = Date.FormatStyle().hour(.conversationalDefaultDigits(amPM: .abbreviated))
        f12.timeZone = TimeZone(secondsFromGMT: timezone) ?? .gmt
        return timeFormat == TimeFormat.twentyfour.rawValue ? f24.format(date) : f12.format(date)
    }

    static func getLongTimefromUnix(dt: Double, timezone: Int) -> String {
        let date = Date(timeIntervalSince1970: dt)
        var f24 = Date.FormatStyle().hour(.twoDigits(amPM: .omitted)).minute(.twoDigits)
        f24.timeZone = TimeZone(secondsFromGMT: timezone) ?? .gmt
        var f12 = Date.FormatStyle().hour(.conversationalDefaultDigits(amPM: .abbreviated)).minute(.twoDigits)
        f12.timeZone = TimeZone(secondsFromGMT: timezone) ?? .gmt
        return timeFormat == TimeFormat.twentyfour.rawValue ? f24.format(date) : f12.format(date)
    }

    static func getDate(dt: Double, timezone: Int) -> String {
        let formatter = DateFormatter()
        formatter.timeZone = TimeZone(secondsFromGMT: timezone) ?? .gmt
        formatter.dateStyle = .full
        return formatter.string(from: Date(timeIntervalSince1970: dt))
    }

    static func getDayDate(dt: Double, timezone: Int) -> (String, String) {
        let date = Date(timeIntervalSince1970: dt)
        let dayFormatter = DateFormatter()
        dayFormatter.timeZone = TimeZone(secondsFromGMT: timezone) ?? .gmt
        dayFormatter.dateFormat = "E"
        let dateFormatter = DateFormatter()
        dateFormatter.timeZone = TimeZone(secondsFromGMT: timezone) ?? .gmt
        dateFormatter.dateFormat = "MMM d"
        return (dayFormatter.string(from: date), dateFormatter.string(from: date))
    }

    static func firstCapitalized(_ s: String) -> String { s.prefix(1).uppercased() + s.dropFirst() }

    static func wmo(code: Int, isDay: Bool = true) -> (icon: String, description: String) {
        switch code {
        case 0: return (isDay ? "sun.max" : "moon.stars", "Clear sky")
        case 1: return (isDay ? "cloud.sun" : "cloud.moon", "Mainly clear")
        case 2: return (isDay ? "cloud.sun" : "cloud.moon", "Partly cloudy")
        case 3: return ("cloud", "Overcast")
        case 45, 48: return ("cloud.fog", "Fog")
        case 51, 53, 55: return ("cloud.drizzle", "Drizzle")
        case 56, 57: return ("cloud.drizzle", "Freezing drizzle")
        case 61, 63, 65: return ("cloud.rain", "Rain")
        case 66, 67: return ("cloud.rain", "Freezing rain")
        case 71, 73, 75, 77: return ("cloud.snow", "Snow")
        case 80, 81, 82: return ("cloud.heavyrain", "Rain showers")
        case 85, 86: return ("cloud.snow", "Snow showers")
        case 95: return ("cloud.bolt", "Thunderstorm")
        case 96, 99: return ("cloud.bolt.rain", "Thunderstorm with hail")
        default: return ("cloud.sun", "Unknown")
        }
    }
}

