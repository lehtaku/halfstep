import SwiftUI

@main struct HalfstepApp: App {
    @State private var model = AppModel()

    var body: some Scene {
        MenuBarExtra {
            PopoverView(model: model)
        } label: {
            HStack(spacing: 3) {
                Image(model.isOn ? "MenuBarIcon" : "MenuBarIconOff")
                if let value = model.menuBarValue {
                    Text(value)
                        .monospacedDigit()
                }
            }
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView()
        }
    }
}
