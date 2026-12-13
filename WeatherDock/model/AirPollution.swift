import Foundation

struct AirPollution {
    var aqi = 0
    var category = "Unknown"
    var dominantPollutant = ""
    var source = "Open-Meteo CAMS"
    var station = ""
    var pollutants = Pollutants()

    var aqi_icon: String {
        switch aqi {
        case 1...50: return "aqi.low"
        case 51...100: return "aqi.medium"
        case 101...200: return "aqi.high"
        case 201...300: return "aqi.high"
        default: return aqi > 300 ? "aqi.high" : "aqi.low"
        }
    }
    var aqi_text: String { category }
}

struct Pollutants {
    var pm25: Double?
    var pm10: Double?
    var co: Double?
    var no2: Double?
    var o3: Double?
    var so2: Double?
    var nh3: Double?
}

enum AQI {
    static func category(for value: Int) -> String {
        switch value {
        case 1...50: return "Good"
        case 51...100: return "Moderate"
        case 101...150: return "Unhealthy for sensitive groups"
        case 151...200: return "Unhealthy"
        case 201...300: return "Very unhealthy"
        case 301...: return "Hazardous"
        default: return "Unknown"
        }
    }
}

