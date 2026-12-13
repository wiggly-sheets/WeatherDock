import SwiftUI

struct SettingsView: View {
    private enum Tabs: Hashable { case general, appearance, about }

    var body: some View {
        TabView {
            GeneralSettingsView()
                .tabItem { Label("General", systemImage: "gearshape") }
                .tag(Tabs.general)
            AppearanceSettingsView()
                .tabItem { Label("Appearance", systemImage: "paintpalette") }
                .tag(Tabs.appearance)
            AboutSettingsView()
                .tabItem { Label("About", systemImage: "info.circle") }
                .tag(Tabs.about)
        }
        .frame(width: 520)
    }
}

