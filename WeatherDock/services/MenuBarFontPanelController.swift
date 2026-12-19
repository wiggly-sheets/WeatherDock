import AppKit

@MainActor
enum MenuBarFontSettings {
    static func apply(name: String, pointSize: Double) {
        let defaults = UserDefaults.standard
        defaults.set(name, forKey: DefaultsKey.menuBarFontName)
        defaults.set(Utils.clampedMenuBarFontSize(pointSize), forKey: DefaultsKey.menuBarFontSize)
        WeatherData.shared.refreshView()
    }

    static func reset() {
        apply(name: "", pointSize: DefaultSettings.menuBarFontSize)
    }
}

@MainActor
final class MenuBarFontPanelController: NSObject, NSFontChanging {
    static let shared = MenuBarFontPanelController()

    func showPanel() {
        let manager = NSFontManager.shared
        manager.target = self
        manager.action = #selector(changeFont(_:))
        let font = Utils.menuBarFont()
        manager.setSelectedFont(font, isMultiple: false)
        NSFontPanel.shared.setPanelFont(font, isMultiple: false)
        manager.orderFrontFontPanel(self)
    }

    @objc func changeFont(_ sender: NSFontManager?) {
        guard let sender else { return }
        let font = sender.convert(Utils.menuBarFont())
        MenuBarFontSettings.apply(name: font.fontName, pointSize: Double(font.pointSize))
    }

    func validModesForFontPanel(_ fontPanel: NSFontPanel) -> NSFontPanel.ModeMask {
        [.face, .size]
    }
}
