import Foundation
import CoreLocation

struct CityResult: Identifiable {
    var id: Int
    var name: String
    var latitude: Double
    var longitude: Double
    var country: String?
    var admin1: String?
    var displayName: String {
        [name, admin1, country].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: ", ")
    }
}

struct RadarFrame: Identifiable {
    var time: Int
    var path: String
    var id: Int { time }
}

struct RadarMaps {
    var host: String
    var frames: [RadarFrame]
}

struct ForecastBundle {
    var current: CurrentWeatherData
    var hourly: [HourData]
    var daily: [DayData]
    var utcOffset: Int
}

enum WeatherAPI {
    private static func get<T: Decodable>(_ url: URL) async throws -> T {
        let (data, response) = try await URLSession.shared.data(from: url)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return try JSONDecoder().decode(T.self, from: data)
    }

    private static func components(_ base: String, _ items: [(String, String)]) -> URL {
        var c = URLComponents(string: base)!
        c.queryItems = items.map { URLQueryItem(name: $0.0, value: $0.1) }
        return c.url!
    }

    static func forecast(latitude: Double, longitude: Double, city: String) async throws -> ForecastBundle {
        let url = components("https://api.open-meteo.com/v1/forecast", [
            ("latitude", "\(latitude)"), ("longitude", "\(longitude)"),
            ("current", "temperature_2m,relative_humidity_2m,apparent_temperature,dew_point_2m,is_day,precipitation,weather_code,cloud_cover,pressure_msl,wind_speed_10m,wind_direction_10m,wind_gusts_10m"),
            ("hourly", "temperature_2m,precipitation_probability,precipitation,weather_code,is_day,relative_humidity_2m,wind_speed_10m,uv_index"),
            ("daily", "weather_code,temperature_2m_max,temperature_2m_min,apparent_temperature_max,apparent_temperature_min,sunrise,sunset,uv_index_max,precipitation_sum,precipitation_probability_max,wind_speed_10m_max,wind_gusts_10m_max"),
            ("timezone", "auto"), ("timeformat", "unixtime"),
            ("temperature_unit", "celsius"), ("wind_speed_unit", "kmh"), ("precipitation_unit", "mm"),
            ("forecast_days", "10"),
        ])
        let r: ForecastResponse = try await get(url)
        let off = r.utc_offset_seconds ?? 0
        let curWmo = r.current.weather_code ?? 3
        let isDay = r.current.is_day ?? 1
        var current = CurrentWeatherData()
        current.dt = Double(r.current.time ?? 0)
        current.timezone = off
        current.weatherCode = curWmo
        current.isDay = isDay == 1
        current.icon = Utils.wmo(code: curWmo, isDay: current.isDay).icon
        current.description = Utils.wmo(code: curWmo, isDay: current.isDay).description
        current.short_desc = String(current.description.split(separator: " ").last ?? "No data")
        current.temperatureC = r.current.temperature_2m ?? 0
        current.feelsLikeC = r.current.apparent_temperature ?? current.temperatureC
        current.dewPointC = r.current.dew_point_2m ?? 0
        current.humidity = Int(r.current.relative_humidity_2m ?? 0)
        current.cloudCover = Int(r.current.cloud_cover ?? 0)
        current.windSpeedKmh = r.current.wind_speed_10m ?? 0
        current.windDirection = Int(r.current.wind_direction_10m ?? 0)
        current.windGustsKmh = r.current.wind_gusts_10m ?? 0
        current.pressureHpa = r.current.pressure_msl ?? r.current.surface_pressure ?? 0
        current.precipitationMm = r.current.precipitation ?? 0
        current.city = city
        let sunrises = (r.daily?.sunrise ?? []).compactMap { $0 }
        let sunsets = (r.daily?.sunset ?? []).compactMap { $0 }
        if let firstSunrise = sunrises.first { current.sunrise = Double(firstSunrise) }
        if let firstSunset = sunsets.first { current.sunset = Double(firstSunset) }
        let uvNow = uvIndexNow(r)
        current.uvIndex = uvNow

        var hourly: [HourData] = []
        if let h = r.hourly {
            for i in h.time.indices {
                let code = h.weather_code?[i] ?? 3
                let day = (h.is_day?[i] ?? 1) == 1
                var hour = HourData()
                hour.dt = Double(h.time[i])
                hour.temperatureC = h.temperature_2m?[i] ?? 0
                hour.precipitationProbability = Int(h.precipitation_probability?[i] ?? 0)
                hour.precipitationMm = h.precipitation?[i] ?? 0
                hour.weatherCode = code
                hour.isDay = day
                hour.icon = Utils.wmo(code: code, isDay: day).icon
                hour.humidity = Int(h.relative_humidity_2m?[i] ?? 0)
                hour.windKmh = h.wind_speed_10m?[i] ?? 0
                hour.uvIndex = h.uv_index?[i] ?? 0
                hourly.append(hour)
            }
        }
        var daily: [DayData] = []
        if let d = r.daily {
            for i in d.time.indices {
                let code = d.weather_code?[i] ?? 3
                var day = DayData()
                day.dt = Double(d.time[i])
                day.temperatureMaxC = d.temperature_2m_max?[i] ?? 0
                day.temperatureMinC = d.temperature_2m_min?[i] ?? 0
                day.apparentMaxC = d.apparent_temperature_max?[i] ?? day.temperatureMaxC
                day.apparentMinC = d.apparent_temperature_min?[i] ?? day.temperatureMinC
                day.description = Utils.wmo(code: code).description
                day.sunrise = Double(d.sunrise?[i] ?? 0)
                day.sunset = Double(d.sunset?[i] ?? 0)
                day.uvMax = d.uv_index_max?[i] ?? 0
                day.precipitationSumMm = d.precipitation_sum?[i] ?? 0
                day.precipitationProbability = Int(d.precipitation_probability_max?[i] ?? 0)
                day.windMaxKmh = d.wind_speed_10m_max?[i] ?? 0
                day.windGustsKmh = d.wind_gusts_10m_max?[i] ?? 0
                day.weatherCode = code
                day.icon = Utils.wmo(code: code).icon
                daily.append(day)
            }
        }
        return ForecastBundle(current: current, hourly: hourly, daily: daily, utcOffset: off)
    }

    private static func uvIndexNow(_ r: ForecastResponse) -> Double {
        guard let h = r.hourly, let now = r.current.time else { return 0 }
        var bestIdx = 0
        var bestDiff = Int.max
        for (i, t) in h.time.enumerated() {
            let diff = abs(t - now)
            if diff < bestDiff { bestDiff = diff; bestIdx = i }
        }
        return h.uv_index?[bestIdx] ?? 0
    }

    static func searchCity(_ query: String) async throws -> [CityResult] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return [] }
        let url = components("https://geocoding-api.open-meteo.com/v1/search", [
            ("name", q), ("count", "6"), ("language", "en"), ("format", "json"),
        ])
        let r: GeocodeResponse = try await get(url)
        return (r.results ?? []).map {
            CityResult(id: $0.id, name: $0.name, latitude: $0.latitude, longitude: $0.longitude, country: $0.country, admin1: $0.admin1)
        }
    }

    static func airQuality(latitude: Double, longitude: Double) async -> AirPollution {
        let token = (UserDefaults.standard.string(forKey: "waqiToken") ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !token.isEmpty, token.caseInsensitiveCompare("demo") != .orderedSame {
            if let waqi = await waqi(latitude: latitude, longitude: longitude, token: token) {
                return waqi
            }
        }
        return await cams(latitude: latitude, longitude: longitude) ?? AirPollution()
    }

    private static func waqi(latitude: Double, longitude: Double, token: String) async -> AirPollution? {
        let url = components("https://api.waqi.info/feed/geo:\(latitude);\(longitude)/", [("token", token)])
        guard let r: WAQIResponse = try? await get(url), r.status == "ok", let data = r.data else { return nil }
        var aq = AirPollution()
        aq.aqi = data.aqi ?? 0
        aq.category = AQI.category(for: aq.aqi)
        aq.dominantPollutant = data.dominentpol ?? ""
        aq.source = "WAQI"
        aq.station = data.city?.name ?? ""
        aq.pollutants = Pollutants(
            pm25: data.iaqi?.pm25?.v, pm10: data.iaqi?.pm10?.v, co: data.iaqi?.co?.v,
            no2: data.iaqi?.no2?.v, o3: data.iaqi?.o3?.v, so2: data.iaqi?.so2?.v, nh3: nil)
        return aq
    }

    private static func cams(latitude: Double, longitude: Double) async -> AirPollution? {
        let url = components("https://air-quality-api.open-meteo.com/v1/air-quality", [
            ("latitude", "\(latitude)"), ("longitude", "\(longitude)"),
            ("current", "pm2_5,pm10,carbon_monoxide,nitrogen_dioxide,ozone,sulphur_dioxide,ammonia,us_aqi,european_aqi"),
            ("timezone", "auto"),
        ])
        guard let r: CAMSResponse = try? await get(url), let c = r.current else { return nil }
        var aq = AirPollution()
        aq.aqi = Int(c.us_aqi ?? 0)
        aq.category = AQI.category(for: aq.aqi)
        aq.source = "Open-Meteo CAMS"
        aq.pollutants = Pollutants(pm25: c.pm2_5, pm10: c.pm10, co: c.carbon_monoxide, no2: c.nitrogen_dioxide, o3: c.ozone, so2: c.sulphur_dioxide, nh3: c.ammonia)
        let candidates: [(String, Double?)] = [("PM2.5", c.pm2_5), ("PM10", c.pm10), ("O3", c.ozone), ("NO2", c.nitrogen_dioxide), ("SO2", c.sulphur_dioxide)]
        aq.dominantPollutant = candidates.compactMap { $0.1 != nil ? $0.0 : nil }.first ?? ""
        return aq
    }

    static func radarMaps() async throws -> RadarMaps {
        let url = URL(string: "https://api.rainviewer.com/public/weather-maps.json")!
        let r: RainViewerResponse = try await get(url)
        let frames = (r.radar?.past ?? []).map { RadarFrame(time: $0.time, path: $0.path) }
        return RadarMaps(host: r.host, frames: frames)
    }
}

private struct ForecastResponse: Decodable {
    var utc_offset_seconds: Int?
    var current: CurrentBlock
    var hourly: HourlyBlock?
    var daily: DailyBlock?
    struct CurrentBlock: Decodable {
        var time: Int?
        var temperature_2m: Double?
        var relative_humidity_2m: Double?
        var apparent_temperature: Double?
        var dew_point_2m: Double?
        var is_day: Int?
        var precipitation: Double?
        var weather_code: Int?
        var cloud_cover: Double?
        var pressure_msl: Double?
        var surface_pressure: Double?
        var wind_speed_10m: Double?
        var wind_direction_10m: Double?
        var wind_gusts_10m: Double?
    }
    struct HourlyBlock: Decodable {
        var time: [Int]
        var temperature_2m: [Double]?
        var precipitation_probability: [Double?]?
        var precipitation: [Double?]?
        var weather_code: [Int?]?
        var is_day: [Int?]?
        var relative_humidity_2m: [Double?]?
        var wind_speed_10m: [Double?]?
        var uv_index: [Double?]?
    }
    struct DailyBlock: Decodable {
        var time: [Int]
        var weather_code: [Int?]?
        var temperature_2m_max: [Double?]?
        var temperature_2m_min: [Double?]?
        var apparent_temperature_max: [Double?]?
        var apparent_temperature_min: [Double?]?
        var sunrise: [Int?]?
        var sunset: [Int?]?
        var uv_index_max: [Double?]?
        var precipitation_sum: [Double?]?
        var precipitation_probability_max: [Double?]?
        var wind_speed_10m_max: [Double?]?
        var wind_gusts_10m_max: [Double?]?
    }
}

private struct GeocodeResponse: Decodable {
    var results: [Result]?
    struct Result: Decodable {
        var id: Int
        var name: String
        var latitude: Double
        var longitude: Double
        var country: String?
        var admin1: String?
    }
}

private struct CAMSResponse: Decodable {
    var current: Current?
    struct Current: Decodable {
        var pm2_5: Double?
        var pm10: Double?
        var carbon_monoxide: Double?
        var nitrogen_dioxide: Double?
        var ozone: Double?
        var sulphur_dioxide: Double?
        var ammonia: Double?
        var us_aqi: Double?
        var european_aqi: Double?
    }
}

private struct WAQIResponse: Decodable {
    var status: String?
    var data: Data?
    struct Data: Decodable {
        var aqi: Int?
        var dominentpol: String?
        var city: City?
        var iaqi: IAQI?
        struct City: Decodable { var name: String? }
        struct IAQI: Decodable {
            var pm25: Value?
            var pm10: Value?
            var co: Value?
            var no2: Value?
            var o3: Value?
            var so2: Value?
            struct Value: Decodable { var v: Double? }
        }
    }
}

private struct RainViewerResponse: Decodable {
    var host: String
    var radar: Radar?
    struct Radar: Decodable { var past: [Frame]? }
    struct Frame: Decodable { var time: Int; var path: String }
}

