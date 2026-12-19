import SwiftUI
import AppKit

@main
struct WeatherDockApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    var body: some Scene {
        Settings {
            SettingsView()
        }
        .windowResizability(.contentSize)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    static var statusItem: NSStatusItem?
    var menu: NSMenu!
    var popOver = NSPopover()
    var clickMonitors: [Any] = []
    private let popoverReopenDelay: TimeInterval = 0.25
    private var lastPopoverClose: TimeInterval = 0

    func applicationDidFinishLaunching(_ notification: Notification) {
        if UserDefaults.standard.double(forKey: "popoverWidth") == 460 {
            UserDefaults.standard.set(600.0, forKey: "popoverWidth")
        }
        UserDefaults.standard.register(defaults: DefaultSettings.userDefaults)
        fileNotifications()
        _ = NetworkManager()
        setupMainView()
        setupMenuItem()
        Task { @MainActor in
            Self.updateMenuButton()
            WeatherData.shared.initData()
        }
    }

    private func setupMainView() {
        popOver.behavior = .transient
        popOver.delegate = self
        popOver.animates = true
        popOver.contentSize = NSSize(width: width(), height: popoverHeight())
        let hosting = NSHostingView(rootView: MainView())
        popOver.contentViewController = NSViewController()
        popOver.contentViewController?.view = hosting
    }

    private func popoverHeight() -> Double {
        let screen = NSScreen.main?.visibleFrame.height ?? 800
        return min(820, max(520, screen - 56))
    }

    private func width() -> Double {
        let w = UserDefaults.standard.double(forKey: "popoverWidth")
        return w == 0 ? DefaultSettings.popoverWidth : w
    }

    private func setupMenuItem() {
        AppDelegate.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = AppDelegate.statusItem?.button {
            Self.configureMenuButton(button: button, title: "--", weather: CurrentWeatherData())
            button.action = #selector(menuButtonToggle)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        let statusBarMenu = NSMenu(title: "Status Bar Menu")
        let refresh = NSMenuItem(title: "Refresh", action: #selector(refresh), keyEquivalent: "r")
        let settings = NSMenuItem(title: "Settings…", action: #selector(openSettings), keyEquivalent: ",")
        let quit = NSMenuItem(title: "Quit WeatherDock", action: #selector(quit), keyEquivalent: "q")
        statusBarMenu.addItem(refresh)
        statusBarMenu.addItem(settings)
        statusBarMenu.addItem(.separator())
        statusBarMenu.addItem(quit)
        menu = statusBarMenu
    }

    private static func menuButtonImage(weather: CurrentWeatherData) -> NSImage? {
        let defaults = UserDefaults.standard
        var type = defaults.string(forKey: "menuBarIconType")
        var colour = defaults.string(forKey: "menuBarIconColor")
        if type == nil || colour == nil {
            let legacyType: String
            let legacyColour: String
            switch defaults.string(forKey: "menuBarIconStyle") {
            case "color": legacyType = "filled"; legacyColour = "color"
            case "nerd": legacyType = "nerd"; legacyColour = "mono"
            default: legacyType = "sf"; legacyColour = "mono"
            }
            if type == nil { type = legacyType }
            if colour == nil { colour = legacyColour }
        }
        let isColour = colour == "color"
        let size = MenuBarIconSize(rawValue: defaults.string(forKey: DefaultsKey.menuBarIconSize) ?? "") ?? .medium
        let config = NSImage.SymbolConfiguration(pointSize: size.symbolPointSize, weight: .regular)
        if type == "nerd" {
            let fill: NSColor? = isColour ? Utils.nerdSymbolColor(code: weather.weatherCode) : nil
            if let image = Utils.nerdImage(code: weather.weatherCode, isDay: weather.isDay, fillColor: fill, pointSize: size.nerdPointSize) { return image }
        }
        let name: String
        switch type {
        case "filled": name = Utils.filledIcon(code: weather.weatherCode, isDay: weather.isDay)
        default: name = weather.icon
        }
        let base = NSImage(systemSymbolName: name, accessibilityDescription: nil)
            ?? NSImage(systemSymbolName: weather.icon, accessibilityDescription: nil)
        if isColour {
            let colourConfig = Utils.sfPalette(for: name).map {
                config.applying(NSImage.SymbolConfiguration(paletteColors: $0))
            } ?? config.applying(NSImage.SymbolConfiguration.preferringMulticolor())
            let image = base?.withSymbolConfiguration(colourConfig)
            image?.isTemplate = false
            return image
        }
        let image = base?.withSymbolConfiguration(config)
        image?.isTemplate = true
        return image
    }

    private static func configureMenuButton(button: NSStatusBarButton, title: String, weather: CurrentWeatherData) {
        button.image = menuButtonImage(weather: weather)
        button.imagePosition = .imageLeft
        button.font = Utils.menuBarFont()
        button.title = title
    }

    @MainActor
    static func updateMenuButton() {
        guard let button = AppDelegate.statusItem?.button else { return }
        let defaults = UserDefaults.standard
        let w = WeatherData.shared.currentWeather
        let aq = WeatherData.shared.airPollution
        var title = ""
        func menuTemp(_ celsius: Double) -> String {
            defaults.bool(forKey: "showTempUnit")
                ? Utils.displayTempString(celsius)
                : "\(Utils.displayTemp(celsius))°"
        }
        if defaults.bool(forKey: "showTemperature") {
            title += menuTemp(w.temperatureC)
        }
        if defaults.bool(forKey: "showDescription"), w.short_desc != "No data", w.dt != 0 {
            if !title.isEmpty { title += " " }
            title += w.short_desc
        }
        if defaults.bool(forKey: "showCityName"), w.city != "Unknown City", w.dt != 0 {
            if !title.isEmpty { title += ", " }
            title += w.city
        }
        if defaults.bool(forKey: "showFeelsLike"), w.dt != 0 {
            if !title.isEmpty { title += " " }
            title += "Feels \(menuTemp(w.feelsLikeC))"
        }
        if defaults.bool(forKey: "showHumidity"), w.dt != 0 {
            if !title.isEmpty { title += " " }
            title += "\(w.humidity)%"
        }
        if defaults.bool(forKey: "showWind"), w.dt != 0 {
            if !title.isEmpty { title += " " }
            title += Utils.displayWind(w.windSpeedKmh)
        }
        if defaults.bool(forKey: "showAQI"), aq.aqi > 0 {
            if !title.isEmpty { title += " " }
            title += "AQI \(aq.aqi)"
        }
        if title.isEmpty, defaults.bool(forKey: "showTemperature") {
            title = defaults.bool(forKey: "showTempUnit") ? "--°\(Utils.getTempMeasurement())" : "--°"
        }
        configureMenuButton(button: button, title: title, weather: w)
    }

    @objc private func menuButtonToggle(sender: AnyObject) {
        let eventType = NSApp.currentEvent?.type
        if eventType == .rightMouseUp {
            if popOver.isShown {
                recordPopoverClose()
                popOver.performClose(sender)
            }
            AppDelegate.statusItem!.menu = menu
            AppDelegate.statusItem!.button?.performClick(nil)
            AppDelegate.statusItem!.menu = nil
        } else {
            if popOver.isShown {
                recordPopoverClose()
                popOver.performClose(sender)
            } else if ProcessInfo.processInfo.systemUptime - lastPopoverClose > popoverReopenDelay {
                guard let button = AppDelegate.statusItem?.button else { return }
                popOver.contentSize = NSSize(width: width(), height: popoverHeight())
                popOver.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
                popOver.contentViewController?.view.window?.makeKey()
                installOutsideClickMonitors()
                Task { @MainActor in WeatherData.shared.getAllData() }
                DispatchQueue.main.async { NSApp.keyWindow?.makeFirstResponder(nil) }
            }
        }
    }

    private func recordPopoverClose() {
        lastPopoverClose = ProcessInfo.processInfo.systemUptime
    }

    private func isStatusButtonEvent(_ event: NSEvent?) -> Bool {
        guard let button = AppDelegate.statusItem?.button else { return false }
        if let event, event.window === button.window { return true }
        guard let window = button.window else { return false }
        let frame = window.convertToScreen(button.convert(button.bounds, to: nil))
        return frame.contains(NSEvent.mouseLocation)
    }

    private func installOutsideClickMonitors() {
        for monitor in clickMonitors { NSEvent.removeMonitor(monitor) }
        clickMonitors = []
        if let global = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown], handler: { [weak self] event in
            guard let self, !self.isStatusButtonEvent(event) else { return }
            self.popOver.performClose(nil)
        }) { clickMonitors.append(global) }
        if let local = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown], handler: { [weak self] event in
            guard let self else { return event }
            if let window = popOver.contentViewController?.view.window, event.window === window { return event }
            if self.isStatusButtonEvent(event) { return event }
            popOver.performClose(nil)
            return event
        }) { clickMonitors.append(local) }
    }

    func popoverWillClose(_ notification: Notification) {
        recordPopoverClose()
    }

    func popoverDidClose(_ notification: Notification) {
        for monitor in clickMonitors { NSEvent.removeMonitor(monitor) }
        clickMonitors = []
    }

    @objc func refresh() { Task { @MainActor in WeatherData.shared.refreshCurrentWeatherData() } }

    @objc func openSettings() { Self.openSettingsWindow() }

    static var settingsWindow: NSWindow?

    // Custom window, not the Settings scene: in this LSUIElement menu-bar app the scene window
    // reliably failed to appear on macOS 26. A plain window with .makeFirstResponder(nil) is the calm-open fallback.
    static func openSettingsWindow() {
        NSApp.activate(ignoringOtherApps: true)
        if settingsWindow == nil {
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 560, height: 540),
                                  styleMask: [.titled, .closable, .miniaturizable, .resizable],
                                  backing: .buffered, defer: false)
            window.title = "Settings"
            window.contentView = NSHostingView(rootView: SettingsView())
            window.setContentSize(NSSize(width: 540, height: 540))
            window.center()
            window.isReleasedWhenClosed = false
            settingsWindow = window
        }
        settingsWindow?.makeKeyAndOrderFront(nil)
        settingsWindow?.makeFirstResponder(nil)
    }

    @objc func quit() { NSApplication.shared.terminate(self) }

    private func fileNotifications() {
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(onWakeNote(note:)), name: NSWorkspace.didWakeNotification, object: nil)
    }

    @objc private func onWakeNote(note: NSNotification) {
        Task { @MainActor in
            WeatherData.shared.getAllData()
            WeatherData.shared.rescheduleTimer()
        }
    }
}

