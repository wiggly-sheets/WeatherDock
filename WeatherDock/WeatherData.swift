import Foundation
import CoreLocation
import Observation

struct SavedLocation: Codable, Hashable, Identifiable {
    var name: String
    var latitude: Double
    var longitude: Double
    var id: String { "\(latitude),\(longitude)" }
}

@MainActor
@Observable
final class WeatherData {
    static let shared = WeatherData()

    var currentWeather = CurrentWeatherData()
    var airPollution = AirPollution()
    var hourly: [HourData] = []
    var daily: [DayData] = []
    var utcOffset = 0
    var isLoading = false
    var errorMessage: String?
    var lastUpdated: Date?
    var selectedDayIndex: Int?
    var savedLocations: [SavedLocation] = [] { didSet { persistSavedLocations() } }
    var latitude = 52.52
    var longitude = 13.41

    private var timer: Timer?
    private var loadTask: Task<Void, Never>?

    private init() {
        if let data = UserDefaults.standard.data(forKey: "savedLocations") {
            savedLocations = (try? JSONDecoder().decode([SavedLocation].self, from: data)) ?? []
        }
        rescheduleTimer()
    }

    private func persistSavedLocations() {
        if let data = try? JSONEncoder().encode(savedLocations) {
            UserDefaults.standard.set(data, forKey: "savedLocations")
        }
    }

    func removeSavedLocation(_ location: SavedLocation) {
        savedLocations.removeAll { $0.id == location.id }
        if abs(latitude - location.latitude) < 0.05, abs(longitude - location.longitude) < 0.05 {
            getDataBy = GetDataBy.location.rawValue
            LocationManager.shared.requestLocation()
        }
    }

    func removeAllSavedLocations() {
        savedLocations = []
        getDataBy = GetDataBy.location.rawValue
        LocationManager.shared.requestLocation()
    }

    func addSavedLocation(_ location: SavedLocation) {
        var list = savedLocations.filter { abs($0.latitude - location.latitude) > 0.05 || abs($0.longitude - location.longitude) > 0.05 }
        list.insert(location, at: 0)
        savedLocations = Array(list.prefix(8))
    }

    var getDataBy: String {
        get { UserDefaults.standard.string(forKey: "getDataBy") ?? DefaultSettings.getDataBy }
        set { UserDefaults.standard.set(newValue, forKey: "getDataBy") }
    }

    var city: String {
        get { UserDefaults.standard.string(forKey: "city") ?? "Unknown City" }
        set { UserDefaults.standard.set(newValue, forKey: "city") }
    }

    func rescheduleTimer() {
        timer?.invalidate()
        let minutes = max(5, UserDefaults.standard.integer(forKey: "refreshIntervalMinutes") == 0
            ? DefaultSettings.refreshIntervalMinutes
            : UserDefaults.standard.integer(forKey: "refreshIntervalMinutes"))
        timer = Timer.scheduledTimer(withTimeInterval: Double(minutes * 60), repeats: true) { _ in
            Task { @MainActor in WeatherData.shared.getAllData() }
        }
    }

    func refreshView() {
        AppDelegate.updateMenuButton()
    }

    func initData() {
        if city.isEmpty || city == "Unknown City" {
            getDataBy = GetDataBy.location.rawValue
        }
        getAllData()
    }

    func getAllData() {
        if getDataBy == GetDataBy.city.rawValue, city != "Unknown City", !city.isEmpty {
            loadByCityName(city)
        } else {
            getDataBy = GetDataBy.location.rawValue
            LocationManager.shared.requestLocation()
        }
    }

    func loadByCityName(_ name: String) {
        loadTask?.cancel()
        loadTask = Task { @MainActor in
            isLoading = true
            defer { isLoading = false }
            do {
                let results = try await WeatherAPI.searchCity(name)
                guard let first = results.first else {
                    errorMessage = "City not found: \(name)"
                    return
                }
                addSavedLocation(SavedLocation(name: first.displayName, latitude: first.latitude, longitude: first.longitude))
                await load(latitude: first.latitude, longitude: first.longitude, cityName: first.displayName)
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    func load(latitude: Double, longitude: Double, cityName: String) async {
        self.latitude = latitude
        self.longitude = longitude
        isLoading = true
        defer { isLoading = false }
        do {
            async let forecast = WeatherAPI.forecast(latitude: latitude, longitude: longitude, city: cityName)
            async let aq = WeatherAPI.airQuality(latitude: latitude, longitude: longitude)
            let bundle = try await forecast
            currentWeather = bundle.current
            hourly = bundle.hourly
            daily = bundle.daily
            utcOffset = bundle.utcOffset
            airPollution = await aq
            errorMessage = nil
            lastUpdated = Date()
            AppDelegate.updateMenuButton()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func refreshCurrentWeatherData() {
        getAllData()
    }

    func hourlyNext(_ count: Int = 48) -> [HourData] {
        let now = Date.now.timeIntervalSince1970
        let upcoming = hourly.filter { $0.dt >= now - 3600 }
        return Array((upcoming.isEmpty ? hourly : upcoming).prefix(count))
    }

    func hourlyTrimmed() -> [HourData] { hourlyNext(24) }
    func dailyTrimmed() -> [DayData] { Array(daily.prefix(7)) }
}

