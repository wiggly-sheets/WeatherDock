import SwiftUI
import AppKit
import CoreText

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

    static func colorScheme(for override: String) -> ColorScheme? {
        switch override {
        case "light": return .light
        case "dark": return .dark
        default: return nil
        }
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
        dayFormatter.dateFormat = "EEEE"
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

    static func filledIcon(code: Int, isDay: Bool = true) -> String {
        switch code {
        case 0: return isDay ? "sun.max.fill" : "moon.stars.fill"
        case 1, 2: return isDay ? "cloud.sun.fill" : "cloud.moon.fill"
        case 3: return "cloud.fill"
        case 45, 48: return "cloud.fog.fill"
        case 51, 53, 55, 56, 57: return "cloud.drizzle.fill"
        case 61, 63, 65: return "cloud.rain.fill"
        case 66, 67: return "cloud.sleet.fill"
        case 71, 73, 75, 77, 85, 86: return "cloud.snow.fill"
        case 80, 81, 82: return "cloud.heavyrain.fill"
        case 95: return "cloud.bolt.fill"
        case 96, 99: return "cloud.bolt.rain.fill"
        default: return isDay ? "cloud.sun.fill" : "cloud.moon.fill"
        }
    }

    static func nerdIcon(code: Int, isDay: Bool = true) -> String {
        let cp: UInt32
        switch code {
        case 0: cp = isDay ? 0xE30D : 0xE32B
        case 1: cp = isDay ? 0xE30C : 0xE379
        case 2: cp = isDay ? 0xE302 : 0xE32E
        case 3: cp = 0xE312
        case 45, 48: cp = 0xE313
        case 51, 53, 55, 56, 57: cp = isDay ? 0xE30B : 0xE328
        case 61, 63, 65: cp = isDay ? 0xE308 : 0xE325
        case 66, 67: cp = isDay ? 0xE306 : 0xE323
        case 71, 73, 75, 77, 85, 86: cp = isDay ? 0xE30A : 0xE327
        case 80, 81, 82: cp = isDay ? 0xE309 : 0xE326
        case 95: cp = isDay ? 0xE30F : 0xE32A
        case 96, 99: cp = isDay ? 0xE304 : 0xE321
        default: cp = isDay ? 0xE302 : 0xE32E
        }
        return String(UnicodeScalar(cp)!)
    }

    private static var loggedNerdFailure = false

    static func sfPalette(for name: String) -> [NSColor]? {
        let cloud = NSColor(srgbRed: 0.52, green: 0.62, blue: 0.78, alpha: 1)
        let cloudDark = NSColor(srgbRed: 0.42, green: 0.52, blue: 0.68, alpha: 1)
        let sun: NSColor = .systemYellow
        let moon = NSColor(srgbRed: 0.72, green: 0.72, blue: 0.92, alpha: 1)
        switch name {
        case "sun.max", "sun.max.fill": return [sun]
        case "moon.stars", "moon.stars.fill": return [moon, sun]
        case "cloud.sun", "cloud.sun.fill": return [sun, cloud]
        case "cloud.moon", "cloud.moon.fill": return [moon, cloud]
        case "cloud", "cloud.fill": return [cloud]
        case "cloud.fog", "cloud.fog.fill": return [cloud, .systemGray]
        case "cloud.drizzle", "cloud.drizzle.fill",
             "cloud.rain", "cloud.rain.fill",
             "cloud.sun.rain", "cloud.sun.rain.fill",
             "cloud.moon.rain", "cloud.moon.rain.fill": return [cloud, .systemBlue]
        case "cloud.heavyrain", "cloud.heavyrain.fill": return [cloudDark, .systemBlue]
        case "cloud.snow", "cloud.snow.fill",
             "cloud.sleet", "cloud.sleet.fill": return [cloud, .systemCyan]
        case "cloud.bolt", "cloud.bolt.fill": return [cloud, sun]
        case "cloud.bolt.rain", "cloud.bolt.rain.fill": return [cloud, sun, .systemBlue]
        default: return nil
        }
    }

    static func nerdSymbolColor(code: Int) -> NSColor {
        switch code {
        case 0, 1: return .systemOrange
        case 51, 53, 55, 56, 57, 61, 63, 65, 80, 81, 82: return .systemBlue
        case 66, 67, 71, 73, 75, 77, 85, 86: return .systemCyan
        case 95, 96, 99: return .systemPurple
        default: return .systemGray
        }
    }

    static func clampedMenuBarFontSize(_ size: Double) -> Double {
        guard size > 0 else { return DefaultSettings.menuBarFontSize }
        return min(max(size, DefaultSettings.menuBarFontSizeRange.lowerBound), DefaultSettings.menuBarFontSizeRange.upperBound)
    }

    static func menuBarFont() -> NSFont {
        let defaults = UserDefaults.standard
        let pointSize = clampedMenuBarFontSize(defaults.double(forKey: DefaultsKey.menuBarFontSize))
        let name = defaults.string(forKey: DefaultsKey.menuBarFontName) ?? ""
        if !name.isEmpty, let font = NSFont(name: name, size: pointSize) { return font }
        return NSFont.systemFont(ofSize: pointSize)
    }

    static func nerdImage(code: Int, isDay: Bool, fillColor: NSColor? = nil, pointSize: CGFloat) -> NSImage? {
        guard let url = Bundle.main.url(forResource: "SymbolsNerdFont-Regular", withExtension: "ttf"),
              let provider = CGDataProvider(url: url as CFURL),
              let cgFont = CGFont(provider) else {
            if !loggedNerdFailure { loggedNerdFailure = true; NSLog("WD nerdImage: bundled font file unavailable") }
            return nil
        }
        let ctFont = CTFontCreateWithGraphicsFont(cgFont, pointSize, nil, nil)
        let attrs: NSDictionary = [kCTFontAttributeName: ctFont]
        guard let attrStr = CFAttributedStringCreate(nil, nerdIcon(code: code, isDay: isDay) as CFString, attrs) else { return nil }
        let line = CTLineCreateWithAttributedString(attrStr)
        let bounds = CTLineGetImageBounds(line, nil)
        let imageSize = NSSize(width: ceil(bounds.width), height: ceil(bounds.height))
        guard imageSize.width > 0, imageSize.height > 0 else { return nil }
        let image = NSImage(size: imageSize)
        image.lockFocus()
        if let ctx = NSGraphicsContext.current?.cgContext {
            ctx.setFillColor((fillColor ?? .black).cgColor)
            ctx.textPosition = CGPoint(x: -bounds.origin.x, y: -bounds.origin.y)
            CTLineDraw(line, ctx)
        }
        image.unlockFocus()
        image.isTemplate = fillColor == nil
        return image
    }
}

