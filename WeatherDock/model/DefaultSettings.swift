import SwiftUI

enum DefaultsKey {
    static let menuBarIconSize = "menuBarIconSize"
    static let menuBarFontName = "menuBarFontName"
    static let menuBarFontSize = "menuBarFontSize"
}

struct DefaultSettings {
    static let unitsOfMeasurement = UnitsOfMeasurement.imperial.rawValue
    static let pressureUnit = PressureUnits.inHg.rawValue
    static let timeFormat = TimeFormat.twelve.rawValue
    static let getDataBy = GetDataBy.location.rawValue
    static let showTemperature = true
    static let showTempUnit = true
    static let menuBarIconType = "sf"
    static let menuBarIconColor = "mono"
    static let menuBarIconSize = MenuBarIconSize.medium.rawValue
    static let menuBarFontName = ""
    static let menuBarFontSize = 12.0
    static let menuBarFontSizeRange = 8.0...24.0
    static let themeOverride = "auto"
    static let popoverMaterial = "glass"
    static let showDescription = false
    static let showCityName = false
    static let showFeelsLike = false
    static let showHumidity = false
    static let showWind = false
    static let showAQI = false
    static let refreshIntervalMinutes = 60
    static let showCharts = true
    static let showHourly = true
    static let showDaily = true
    static let showRadar = true
    static let showAirQuality = true
    static let chartMetric = "temperature"
    static let accent = "blue"
    static let popoverWidth = 600.0
    static let windUnit = "auto"

    static var userDefaults: [String: Any] {
        [
            "unitsOfMeasurement": unitsOfMeasurement,
            "pressureUnit": pressureUnit,
            "timeFormat": timeFormat,
            "getDataBy": getDataBy,
            "showTemperature": showTemperature,
            "showTempUnit": showTempUnit,
            "menuBarIconType": menuBarIconType,
            "menuBarIconColor": menuBarIconColor,
            DefaultsKey.menuBarIconSize: menuBarIconSize,
            DefaultsKey.menuBarFontName: menuBarFontName,
            DefaultsKey.menuBarFontSize: menuBarFontSize,
            "themeOverride": themeOverride,
            "popoverMaterial": popoverMaterial,
            "showDescription": showDescription,
            "showCityName": showCityName,
            "showFeelsLike": showFeelsLike,
            "showHumidity": showHumidity,
            "showWind": showWind,
            "showAQI": showAQI,
            "refreshIntervalMinutes": refreshIntervalMinutes,
            "showCharts": showCharts,
            "showHourly": showHourly,
            "showDaily": showDaily,
            "showRadar": showRadar,
            "showAirQuality": showAirQuality,
            "chartMetric": chartMetric,
            "accent": accent,
            "popoverWidth": popoverWidth,
            "windUnit": windUnit,
        ]
    }
}

enum UnitsOfMeasurement: String, CaseIterable, Identifiable {
    case metric, imperial
    var id: String { rawValue }
}

enum PressureUnits: String, CaseIterable, Identifiable {
    case hPa, mmHg, inHg
    var id: String { rawValue }
}

enum TimeFormat: String, CaseIterable, Identifiable {
    case twelve, twentyfour
    var id: String { rawValue }
}

enum GetDataBy: String, Identifiable {
    case location, city
    var id: String { rawValue }
}

enum MenuBarIconSize: String, CaseIterable, Identifiable {
    case small, medium, large
    var id: String { rawValue }
    var symbolPointSize: CGFloat {
        switch self {
        case .small: return 10
        case .medium: return 12
        case .large: return 15
        }
    }
    var nerdPointSize: CGFloat {
        switch self {
        case .small: return 14
        case .medium: return 16
        case .large: return 20
        }
    }
}

enum AccentName: String, CaseIterable, Identifiable {
    case system, blue, teal, orange, purple, pink, indigo
    var id: String { rawValue }
}

